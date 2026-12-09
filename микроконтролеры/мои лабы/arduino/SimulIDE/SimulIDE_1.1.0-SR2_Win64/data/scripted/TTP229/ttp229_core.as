IoPort@ ka = component.getPort("PORTA");
IoPort@ kb = component.getPort("PORTB");
IoPin@ scl = component.getPin("SCL");
IoPin@ sdo = component.getPin("SDO");
IoPin@ vcc = component.getPin("VCC");
IoPin@ gnd = component.getPin("GND");
uint index=0, snapshot=0;
bool oldClock=true, busy=false, powered=false, bitStarted=false;
uint keys() { return (ka.getInpState() & 255) | ((kb.getInpState() & 255)<<8); }
void setup() { print("TTP229 setup"); }
void reset() {
 busy=true; index=0; snapshot=0; powered=false; bitStarted=false;
 ka.setPinMode(1); kb.setPinMode(1); scl.setPinMode(1); vcc.setPinMode(1); gnd.setPinMode(1);
 sdo.setPinMode(3); sdo.setOutState(true);
 oldClock=scl.getInpState();
 scl.changeCallBack(element,true); ka.changeCallBack(element,true); kb.changeCallBack(element,true); vcc.changeCallBack(element,true); gnd.changeCallBack(element,true);
 busy=false;
}
void voltChanged() {
 if(busy) return; busy=true;
 bool c=scl.getInpState();
 bool ok=vcc.getInpState() && !gnd.getInpState();
 if(!ok) { index=0; powered=false; bitStarted=false; sdo.setOutState(true); }
 else {
  if(!powered) { index=0; powered=true; bitStarted=false; }
  if(!c && oldClock) {
   bitStarted=true;
   if(index==0) snapshot=keys();
   sdo.setOutState((snapshot & (1<<index))==0);
  } else if(c && !oldClock && bitStarted) {
   bitStarted=false;
   index++; if(index==16) {index=0; sdo.setOutState(true);}
  }
 }
 oldClock=c; busy=false;
}
