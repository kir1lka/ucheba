IoPin@ ss=component.getPin("SS");
IoPin@ sck=component.getPin("SCK");
IoPin@ mosi=component.getPin("MOSI");
IoPin@ miso=component.getPin("MISO");
IoPin@ rst=component.getPin("RST");
IoPin@ irq=component.getPin("IRQ");
IoPin@ vcc=component.getPin("VCC");
IoPin@ gnd=component.getPin("GND");
IoPin@ k1=component.getPin("K1");
IoPin@ k2=component.getPin("K2");
IoPin@ k3=component.getPin("K3");
uint card=0;
uint currentCard(){ if(k1.getInpState()) return 1; if(k2.getInpState()) return 2; if(k3.getInpState()) return 3; return 0; }
bool busy=false, oldClock=false, selected=false, reading=false, first=true;
uint bits=0, rx=0, tx=0, reg=0;

array<uint> regs(64,0), fifo(64,0);
array<uint> mem1(1024,0);
array<uint> mem2(1024,0);
array<uint> mem3(1024,0);
uint count=0, pos=0;
bool halted=false;
bool writePending=false;
uint writeBlock=0;
uint writeCard=0;
bool seeded=false;
void clearRegs(){ for(uint i=0;i<64;i++) regs[i]=0; count=0; pos=0; halted=false; writePending=false; regs[55]=146; }
void pushByte(uint b){ if(count<64) fifo[count++]=b&255; }
uint crcA(uint n){ uint crc=0x6363; for(uint i=0;i<n;i++){ uint b=(fifo[i]^(crc&255))&255; b=(b^(b<<4))&255; crc=((crc>>8)^(b<<8)^(b<<3)^(b>>4))&65535; } return crc; }
uint readReg(uint r){ if(r==9){ if(pos<count) return fifo[pos++]; return 0; } if(r==10) return count-pos; return regs[r]; }
void transceive(){
 uint frameLength=count;
 uint a=count>0?fifo[0]:0; uint b=count>1?fifo[1]:0;
 count=0; pos=0; regs[6]=0; regs[12]=0; regs[4]=0x30;
 uint c=currentCard();
 if(c!=card){ card=c; halted=false; }
 if(card==0){ writePending=false; halted=false; regs[4]=1; return; }
 if(writePending){
  writePending=false;
  if(frameLength!=18 || card!=writeCard || (regs[8]&8)==0){ regs[4]=1; return; }
  uint checkCrc=crcA(16);
  if(fifo[16]!=(checkCrc&255) || fifo[17]!=(checkCrc>>8)){ regs[4]=1; return; }
  for(uint w=0;w<16;w++){
   if(card==1) mem1[writeBlock*16+w]=fifo[w];
   else if(card==2) mem2[writeBlock*16+w]=fifo[w];
   else mem3[writeBlock*16+w]=fifo[w];
  }
  pushByte(0x0A); regs[12]=4; return;
 }
 if(a==0x26 || a==0x52){ if(halted && a==0x26){ regs[4]=1; return; } halted=false; pushByte(4); pushByte(0); }
 else if(a==0x93 && b==0x20 && !halted){ if(card==1){ pushByte(0xDE); pushByte(0xAD); pushByte(0xBE); pushByte(0xEF); } else if(card==2){ pushByte(0x12); pushByte(0x34); pushByte(0x56); pushByte(0x78); } else { pushByte(0xA1); pushByte(0xB2); pushByte(0xC3); pushByte(0xD4); } pushByte(fifo[0]^fifo[1]^fifo[2]^fifo[3]); }
 else if(a==0x93 && b==0x70 && !halted){ pushByte(8); uint crc=crcA(1); pushByte(crc&255); pushByte(crc>>8); }
 else if(a==0xA0 && !halted){
  if(frameLength!=4 || b>=64 || b==0 || (b&3)==3 || (regs[8]&8)==0){ regs[4]=1; return; }
  writeBlock=b; writeCard=card; writePending=true;
  pushByte(0x0A); regs[12]=4;
 }
 else if(a==0x30 && !halted){
  if(b>=64 || (regs[8]&8)==0){ regs[4]=1; return; }
  for(uint j=0;j<16;j++){
   if(card==1) pushByte(mem1[b*16+j]);
   else if(card==2) pushByte(mem2[b*16+j]);
   else pushByte(mem3[b*16+j]);
  }
  uint readCrc=crcA(16);
  pushByte(readCrc&255);
  pushByte(readCrc>>8);
 }
 else if(a==0x50 && b==0){ halted=true; regs[4]=1; }
 else regs[4]=1;
}
void authenticate(){
 bool ok=count==12 && card!=0 && currentCard()==card && !halted;
 if(ok){
  ok=(fifo[0]==0x60 || fifo[0]==0x61) && fifo[1]<64;
  for(uint i=2;i<8;i++) if(fifo[i]!=255) ok=false;
  if(card==1) ok=ok && fifo[8]==0xDE && fifo[9]==0xAD && fifo[10]==0xBE && fifo[11]==0xEF;
  else if(card==2) ok=ok && fifo[8]==0x12 && fifo[9]==0x34 && fifo[10]==0x56 && fifo[11]==0x78;
  else if(card==3) ok=ok && fifo[8]==0xA1 && fifo[9]==0xB2 && fifo[10]==0xC3 && fifo[11]==0xD4;
 }
 count=0; pos=0; regs[6]=0;
 if(ok){ regs[8]=regs[8]|8; regs[4]=0x10; }
 else { regs[8]=regs[8]&(~uint(8)); regs[4]=1; }
}
void writeReg(uint r,uint b){
 if(r==55) return;
 if(r==9){ pushByte(b); return; }
 if(r==10){ if((b&128)!=0){ count=0; pos=0; } return; }
 if(r==4 || r==5){ regs[r]=regs[r]&(~b); return; }
 regs[r]=b;
 if(r==1){ if(b==15) clearRegs(); else if(b==14) authenticate(); else if(b==3){ uint crc=crcA(count); regs[33]=crc>>8; regs[34]=crc&255; regs[5]=regs[5]|4; } }
 if(r==13 && (b&128)!=0 && regs[1]==12) transceive();
}

void setup(){ mem1[1023]=0; mem2[1023]=0; mem3[1023]=0; print("RC522 memory allocated"); }
void reset(){
 busy=true; clearRegs();
 if(!seeded){ mem1[64]=0x11; mem2[64]=0x22; mem3[64]=0x33; seeded=true; }
 ss.setPinMode(1); sck.setPinMode(1); mosi.setPinMode(1); rst.setPinMode(1); vcc.setPinMode(1); gnd.setPinMode(1); k1.setPinMode(1); k2.setPinMode(1); k3.setPinMode(1); card=0;
 miso.setPinMode(1); irq.setPinMode(3); irq.setOutState(false);
 selected=false; first=true; bits=0; rx=0; tx=0; reg=0; reading=false; oldClock=sck.getInpState();
 ss.changeCallBack(element,true); sck.changeCallBack(element,true); rst.changeCallBack(element,true); vcc.changeCallBack(element,true); gnd.changeCallBack(element,true); k1.changeCallBack(element,true); k2.changeCallBack(element,true); k3.changeCallBack(element,true);
 busy=false;
}
void voltChanged(){
 if(busy) return; busy=true;
 uint ccard=currentCard(); if(ccard!=card){ card=ccard; halted=false; writePending=false; regs[8]=0; }
 bool c=sck.getInpState();
 bool active=!ss.getInpState() && rst.getInpState() && vcc.getInpState() && !gnd.getInpState();
 if(!active){ if(selected) miso.setPinMode(1); selected=false; }
 else if(!selected){ selected=true; first=true; bits=0; rx=0; tx=0; reading=false; miso.setOutState(false); miso.setPinMode(3); }
 else if(c && !oldClock){
  rx=(rx<<1)|(mosi.getInpState()?1:0); bits++;
  if(bits==8){
   if(first){ reg=(rx>>1)&63; reading=(rx&128)!=0; first=false; tx=reading?readReg(reg):0; }
   else if(reading){ tx=rx==0?0:readReg(reg); }
   else { writeReg(reg,rx); tx=0; }
   bits=0; rx=0;
  }
 } else if(!c && oldClock){ miso.setOutState((tx & (128>>bits))!=0); }
 oldClock=c; busy=false;
}
