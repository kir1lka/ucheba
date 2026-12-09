IoPort@ gpio = component.getPort("PORTA");
IoPin@ a0 = component.getPin("A0");
IoPin@ a1 = component.getPin("A1");
IoPin@ rst = component.getPin("RESET");
IoPin@ scl = component.getPin("SCL");
IoPin@ sda = component.getPin("SDA");
IoPin@ irq = component.getPin("INT");
IoPin@ vcc = component.getPin("VCC");
IoPin@ gnd = component.getPin("GND");
uint cfg=255, outreg=255, pol=0, reg=0, baseline=0;
uint phase=0, bits=0, dataByte=0, tx=0;
bool oldScl=true, oldSda=true, busy=false, ack=false, reading=false, first=true, powered=false;
void setup() { print("PCA9538 setup"); }
void drive(bool high) { sda.setOutState(high); }
void apply() {
 for(uint i=0;i<8;i++) {
  IoPin@ p=component.getPin("P"+i);
  p.setOutState((outreg & (1<<i))!=0);
  p.setPinMode((cfg & (1<<i))!=0 ? 1 : 3);
 }
}
void defaults() { cfg=255; outreg=255; pol=0; reg=0; phase=0; bits=0; drive(true); apply(); baseline=gpio.getInpState(); irq.setOutState(true); }
void reset() {
 busy=true;
 gpio.setPinMode(1); a0.setPinMode(1); a1.setPinMode(1); rst.setPinMode(1); scl.setPinMode(1); vcc.setPinMode(1); gnd.setPinMode(1);
 sda.setPinMode(2); irq.setPinMode(2); defaults(); powered=false;
 oldScl=scl.getInpState(); oldSda=sda.getInpState();
 scl.changeCallBack(element,true); sda.changeCallBack(element,true); rst.changeCallBack(element,true); vcc.changeCallBack(element,true); gnd.changeCallBack(element,true); gpio.changeCallBack(element,true);
 busy=false;
}
uint readReg() {
 if(reg==0) { uint v=gpio.getInpState(); baseline=v; irq.setOutState(true); return (v ^ (pol & cfg)) & 255; }
 if(reg==1) return outreg;
 if(reg==2) return pol;
 return cfg;
}
void writeReg(uint v) { if(reg==1) outreg=v; if(reg==2) pol=v; if(reg==3) cfg=v; apply(); }
void sendBit() { drive((tx & (128 >> bits))!=0); }
void voltChanged() {
 if(busy) return; busy=true;
 bool c=scl.getInpState(), d=sda.getInpState();
 bool ok=vcc.getInpState() && !gnd.getInpState() && rst.getInpState();
 if(!ok) { if(powered) defaults(); powered=false; }
 else {
  if(!powered) { defaults(); powered=true; }
  if(c && oldScl && d!=oldSda) { phase=d?0:1; bits=0; dataByte=0; first=true; drive(true); }
  else if(c && !oldScl) {
   if(phase==1 || phase==2) { dataByte=(dataByte<<1)|(d?1:0); bits++; if(bits==8) {
    if(phase==1) { uint addr=112+(a0.getInpState()?1:0)+(a1.getInpState()?2:0); ack=(dataByte>>1)==addr; reading=(dataByte&1)!=0; }
    else { ack=true; if(first) {reg=dataByte&3; first=false;} else writeReg(dataByte); }
    phase=3;
   }} else if(phase==4) phase=5;
   else if(phase==6) {bits++; if(bits==8) phase=7;}
   else if(phase==8) {ack=!d; phase=9;}
  } else if(!c && oldScl) {
   if(phase==3) {drive(!ack); phase=4;}
   else if(phase==5) {drive(true); bits=0; dataByte=0; if(!ack) phase=0; else if(reading) {tx=readReg(); phase=6; sendBit();} else phase=2;}
   else if(phase==6) sendBit();
   else if(phase==7) {drive(true); phase=8;}
   else if(phase==9) {if(ack) {bits=0; tx=readReg(); phase=6; sendBit();} else phase=0;}
  }
  if(((gpio.getInpState() ^ baseline)&cfg)!=0) irq.setOutState(false); else irq.setOutState(true);
 }
 oldScl=scl.getInpState(); oldSda=sda.getInpState(); busy=false;
}
