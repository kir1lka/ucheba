IoPin@ clk = component.getPin("CLK");
IoPin@ key1 = component.getPin("K1");
IoPin@ key2 = component.getPin("K2");
IoPin@ key3 = component.getPin("K3");
IoPin@ key4 = component.getPin("K4");
IoPin@ key5 = component.getPin("K5");
IoPin@ key6 = component.getPin("K6");
IoPin@ key7 = component.getPin("K7");
IoPin@ key8 = component.getPin("K8");
IoPin@ key9 = component.getPin("K9");
IoPin@ key10 = component.getPin("K10");
IoPin@ key11 = component.getPin("K11");
IoPin@ key12 = component.getPin("K12");
IoPin@ key13 = component.getPin("K13");
IoPin@ key14 = component.getPin("K14");
IoPin@ key15 = component.getPin("K15");
IoPin@ key16 = component.getPin("K16");
IoPin@ key17 = component.getPin("K17");
IoPin@ key18 = component.getPin("K18");
IoPin@ key19 = component.getPin("K19");
IoPin@ key20 = component.getPin("K20");
IoPin@ key21 = component.getPin("K21");
IoPin@ outPin = component.getPin("OUT");
IoPin@ vcc = component.getPin("VCC");
IoPin@ gnd = component.getPin("GND");
uint ticks=0, phase=0, bitIndex=0;
uint frame=0xBA45FF00;
bool active=false, previous=false;
void setup() {}
void reset() {
 clk.setPinMode(1); key1.setPinMode(1); key2.setPinMode(1); key3.setPinMode(1); key4.setPinMode(1); key5.setPinMode(1); key6.setPinMode(1); key7.setPinMode(1); key8.setPinMode(1); key9.setPinMode(1); key10.setPinMode(1); key11.setPinMode(1); key12.setPinMode(1); key13.setPinMode(1); key14.setPinMode(1); key15.setPinMode(1); key16.setPinMode(1); key17.setPinMode(1); key18.setPinMode(1); key19.setPinMode(1); key20.setPinMode(1); key21.setPinMode(1); vcc.setPinMode(1); gnd.setPinMode(1);
 outPin.setPinMode(3); outPin.setOutState(true);
 ticks=0; phase=0; bitIndex=0; active=false; previous=false;
}
void extClock(bool clkState) {
 if(!clkState) return;
 if(!vcc.getInpState() || gnd.getInpState()) {
  active=false; previous=false; outPin.setOutState(true); return;
 }
 uint command=256;
 if(key1.getInpState()) command=0x45;
 else if(key2.getInpState()) command=0x46;
 else if(key3.getInpState()) command=0x47;
 else if(key4.getInpState()) command=0x44;
 else if(key5.getInpState()) command=0x40;
 else if(key6.getInpState()) command=0x43;
 else if(key7.getInpState()) command=0x07;
 else if(key8.getInpState()) command=0x15;
 else if(key9.getInpState()) command=0x09;
 else if(key10.getInpState()) command=0x16;
 else if(key11.getInpState()) command=0x19;
 else if(key12.getInpState()) command=0x0D;
 else if(key13.getInpState()) command=0x0C;
 else if(key14.getInpState()) command=0x18;
 else if(key15.getInpState()) command=0x5E;
 else if(key16.getInpState()) command=0x08;
 else if(key17.getInpState()) command=0x1C;
 else if(key18.getInpState()) command=0x5A;
 else if(key19.getInpState()) command=0x42;
 else if(key20.getInpState()) command=0x52;
 else if(key21.getInpState()) command=0x4A;
 bool pressed=command!=256;
 if(!active) {
  if(pressed && !previous) {
   frame=((255-command)<<24)|(command<<16)|0xFF00;
   active=true; phase=0; bitIndex=0; ticks=9000; outPin.setOutState(false);
  }
  previous=pressed; return;
 }
 previous=pressed;
 if(ticks>0) ticks--;
 if(ticks>0) return;
 if(phase==0) { outPin.setOutState(true); ticks=4500; phase=1; }
 else if(phase==1) { outPin.setOutState(false); ticks=560; phase=2; }
 else if(phase==2) { outPin.setOutState(true); ticks=((frame>>bitIndex)&1)!=0 ? 1690 : 560; phase=3; }
 else if(phase==3) {
  bitIndex++; outPin.setOutState(false); ticks=560;
  if(bitIndex==32) phase=4; else phase=2;
 } else { outPin.setOutState(true); active=false; }
}
