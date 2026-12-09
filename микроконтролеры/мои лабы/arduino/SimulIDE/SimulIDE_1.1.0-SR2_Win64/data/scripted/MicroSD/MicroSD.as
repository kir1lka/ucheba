IoPin@ cs=component.getPin("CS");
IoPin@ sck=component.getPin("SCK");
IoPin@ mosi=component.getPin("MOSI");
IoPin@ miso=component.getPin("MISO");
IoPin@ vcc=component.getPin("VCC");
IoPin@ gnd=component.getPin("GND");
bool busy=false, selected=false, oldClock=false, idle=true, app=false;
uint bits=0, rx=0, tx=255, n=0, pos=0, count=0;
array<uint> frame(6,0), reply(516,255);
array<uint> memory(65536,0), sectorIds(128,0xFFFFFFFF), pending(512,0);
array<uint> boot(512,0);
int findSector(uint block){ for(uint i=0;i<128;i++) if(sectorIds[i]==block) return int(i); return -1; }
uint readByte(uint block,uint i,int slot){ if(slot>=0) return memory[uint(slot)*512+i]; if(block==0) return boot[i]; if(block==1 || block==33){ if(i==0) return 0xF8; if(i<4) return 255; } return 0; }
uint writeState=0, writeBlock=0, writeIndex=0;
void push(uint b){ reply[count++]=b&255; }
void command(){
 uint cmd=frame[0]&63; bool wasApp=app; app=false; pos=0; count=0;
 uint r=idle?1:0;
 if(cmd==0){ idle=true; push(1); }
 else if(cmd==8){ push(r); push(0); push(0); push(1); push(frame[4]); }
 else if(cmd==55){ app=true; push(r); }
 else if(cmd==41 && wasApp){ idle=false; push(0); }
 else if(cmd==58){ push(r); push(idle?0:0x80); push(0xFF); push(0x80); push(0); }
 else if(cmd==13){ push(r); push(0); }
 else if(cmd==16 && !idle){ push(0); }
 else if(cmd==17 && !idle){
  uint addr=(frame[1]<<24)|(frame[2]<<16)|(frame[3]<<8)|frame[4];
  if((addr&511)!=0 || (addr>>9)>=8192){ push(0x20); }
  else {
   push(0); push(0xFE);
   uint block=addr>>9;
   int slot=findSector(block);
   uint crc=0;
   for(uint i=0;i<512;i++){
    uint v=readByte(block,i,slot); push(v);
    crc ^= v<<8;
    for(uint j=0;j<8;j++) crc=((crc<<1)^((crc&0x8000)!=0?0x1021:0))&0xFFFF;
   }
   push(crc>>8); push(crc&255);
  }
 }
 else if(cmd==24 && !idle){
  uint addr=(frame[1]<<24)|(frame[2]<<16)|(frame[3]<<8)|frame[4];
  if((addr&511)!=0 || (addr>>9)>=8192) push(0x20);
  else { writeBlock=addr>>9; writeIndex=0; writeState=1; push(0); }
 }
 else { push(r|4); }
}
uint exchange(uint b){
 if(pos<count) return reply[pos++];
 if(writeState==1){ if(b==0xFE){writeState=2; writeIndex=0;} return 255; }
 if(writeState==2){ pending[writeIndex++]=b; if(writeIndex==512) writeState=3; return 255; }
 if(writeState==3){ writeState=4; return 255; }
 if(writeState==4){
  int slot=findSector(writeBlock);
  if(slot<0){ for(uint j=0;j<128;j++){ if(sectorIds[j]==0xFFFFFFFF){slot=int(j); sectorIds[j]=writeBlock; break;} } }
  if(slot>=0){ for(uint i=0;i<512;i++) memory[uint(slot)*512+i]=pending[i]; } writeState=0; pos=0; count=0;
  push(slot>=0?0x05:0x0D); push(0); push(0); push(255); return reply[pos++];
 }
 if(n==0 && (b&0xC0)!=0x40) return 255;
 frame[n++]=b;
 if(n==6){ n=0; command(); if(pos<count) return reply[pos++]; }
 return 255;
}
void setup(){
 boot[0]=235;
 boot[1]=60;
 boot[2]=144;
 boot[3]=77;
 boot[4]=83;
 boot[5]=68;
 boot[6]=79;
 boot[7]=83;
 boot[8]=53;
 boot[9]=46;
 boot[10]=48;
 boot[12]=2;
 boot[13]=1;
 boot[14]=1;
 boot[16]=2;
 boot[18]=2;
 boot[20]=32;
 boot[21]=248;
 boot[22]=32;
 boot[24]=32;
 boot[26]=64;
 boot[36]=128;
 boot[38]=41;
 boot[39]=64;
 boot[40]=226;
 boot[41]=1;
 boot[43]=83;
 boot[44]=73;
 boot[45]=77;
 boot[46]=85;
 boot[47]=76;
 boot[48]=73;
 boot[49]=68;
 boot[50]=69;
 boot[51]=32;
 boot[52]=83;
 boot[53]=68;
 boot[54]=70;
 boot[55]=65;
 boot[56]=84;
 boot[57]=49;
 boot[58]=54;
 boot[59]=32;
 boot[60]=32;
 boot[61]=32;
 boot[510]=85;
 boot[511]=170;
 print("MicroSD FAT16 initialized");
}
void reset(){
 busy=true; cs.setPinMode(1); sck.setPinMode(1); mosi.setPinMode(1); vcc.setPinMode(1); gnd.setPinMode(1); miso.setPinMode(1);
 writeState=0; selected=false; idle=true; app=false; bits=0; rx=0; tx=255; n=0; pos=0; count=0; oldClock=sck.getInpState();
 cs.changeCallBack(element,true); sck.changeCallBack(element,true); vcc.changeCallBack(element,true); gnd.changeCallBack(element,true); busy=false;
}
void voltChanged(){
 if(busy) return; busy=true;
 bool c=sck.getInpState(); bool active=!cs.getInpState() && vcc.getInpState() && !gnd.getInpState();
 if(!active){ if(selected) miso.setPinMode(1); selected=false; writeState=0; }
 else if(!selected){ selected=true; writeState=0; bits=0; rx=0; tx=255; n=0; pos=0; count=0; miso.setOutState(true); miso.setPinMode(3); }
 else if(c && !oldClock){ rx=(rx<<1)|(mosi.getInpState()?1:0); bits++; if(bits==8){ tx=exchange(rx); bits=0; rx=0; } }
 else if(!c && oldClock){ miso.setOutState((tx&(128>>bits))!=0); }
 oldClock=c; busy=false;
}
