IoPin@ SDA = component.getPin("SDA");
IoPin@ SCL = component.getPin("SCL");
IoPin@ CLK = component.getPin("CLK");
IoPin@ TEMP = component.getPin("TEMP");
IoPin@ SQW = component.getPin("SQW");
IoPin@ K32 = component.getPin("K32");
uint ticks = 0;
uint phaseClock = 0;
bool sqwLow = false;
bool k32Low = false;
void updateOutputs() {
    bool low = false;
    if ((reg[0x0E] & 4)!=0) {
        low = (reg[0x0E] & reg[0x0F] & 3)!=0;
    } else {
        uint halfPeriod = 32768;
        uint mode = (reg[0x0E] >> 3) & 3;
        if (mode==1) halfPeriod=32;
        if (mode==2) halfPeriod=8;
        if (mode==3) halfPeriod=4;
        low = ((phaseClock / halfPeriod) & 1)!=0;
    }
    if (low != sqwLow) { sqwLow=low; SQW.setStateZ(!low); }
    bool low32 = (reg[0x0F]&8)!=0 && (phaseClock&1)!=0;
    if (low32 != k32Low) { k32Low=low32; K32.setStateZ(!low32); }
}
array<uint> snapshot(7,0);
const int ESPERA = 0;
const int RECIBIR = 1;
const int ACK_ESCLAVO = 2;
const int TRANSMITIR = 3;
const int ACK_MASTER = 4;
const int FIN = 5;
array<uint> reg(256, 0);
int fase = ESPERA;
int bits = 0;
uint recibido = 0;
uint pointer = 0;
uint txDato = 0;
int txBit = 7;
bool primerDato = true;
bool direccionCorrecta = false;
bool direccionLectura = false;
bool novenoAlto = false;
bool oldSCL = true;
bool oldSDA = true;
bool procesando = false;
bool sdaForzada = false;
bool iniciarTxTrasAck = false;
bool siguienteEsValor = false;
bool masterConfirmo = false;

void releaseSDA()
{
    sdaForzada = false;
    SDA.setStateZ(true);
}

void pullSDA()
{
    sdaForzada = true;
    SDA.setOutState(false);
    SDA.setStateZ(false);
}

// Stage 1: static calendar registers, BCD encoding.
void resetRegisters()
{
    for (uint i=0; i<256; i++) reg[i]=0;
    reg[0]=0x00; reg[1]=0x00; reg[2]=0x12;
    reg[3]=0x05; reg[4]=0x01; reg[5]=0x01; reg[6]=0x26;
    reg[0x0E]=0x04; reg[0x0F]=0x88;
    reg[0x11]=25; reg[0x12]=0;
    pointer=0;
}
int fromBCD(uint v) { return int((v >> 4)*10 + (v & 15)); }
uint toBCD(int v) { return uint(((v / 10) << 4) | (v % 10)); }
int daysInMonth(int m, int y) {
    if (m == 2) {
        if (y % 4 == 0 && (y % 100 != 0 || y % 400 == 0)) return 29;
        return 28;
    }
    if (m == 4 || m == 6 || m == 9 || m == 11) return 30;
    return 31;
}
void tickSecond() {
    int sec = fromBCD(reg[0] & 0x7F)+1;
    if (sec < 60) { reg[0]=toBCD(sec); return; }
    reg[0]=0;
    int mins=fromBCD(reg[1] & 0x7F)+1;
    if (mins < 60) { reg[1]=toBCD(mins); return; }
    reg[1]=0;
    bool mode12=(reg[2]&0x40)!=0;
    int hrs=fromBCD(reg[2]&0x3F);
    if (mode12) {
        hrs=fromBCD(reg[2]&0x1F)%12;
        if ((reg[2]&0x20)!=0) hrs+=12;
    }
    hrs=(hrs+1)%24;
    if (mode12) {
        int h12=hrs%12;
        if (h12==0) h12=12;
        reg[2]=0x40 | toBCD(h12);
        if (hrs>=12) reg[2]=reg[2]|0x20;
    } else reg[2]=toBCD(hrs);
    if (hrs!=0) return;
    reg[3]=(reg[3]%7)+1;
    int dd=fromBCD(reg[4]&0x3F)+1;
    int mm=fromBCD(reg[5]&0x1F);
    int yy=fromBCD(reg[6]);
    uint century=reg[5]&0x80;
    int fullYear=2000+yy;
    if (century!=0) fullYear+=100;
    if (dd>daysInMonth(mm,fullYear)) {
        dd=1; mm++;
        if (mm>12) { mm=1; yy++; if(yy>99) { yy=0; century=century^0x80; } }
    }
    reg[4]=toBCD(dd); reg[5]=century|toBCD(mm); reg[6]=toBCD(yy);
}
int alarmHour(uint v) {
    if ((v & 0x40)!=0) {
        int h=fromBCD(v & 0x1F)%12;
        if ((v & 0x20)!=0) h+=12;
        return h;
    }
    return fromBCD(v & 0x3F);
}
bool alarmMatch(uint base, bool first) {
    uint p=base;
    if (first) {
        if ((reg[p]&0x80)==0 && (reg[p]&0x7F)!=(reg[0]&0x7F)) return false;
        p++;
    } else if (reg[0]!=0) return false;
    if ((reg[p]&0x80)==0 && (reg[p]&0x7F)!=(reg[1]&0x7F)) return false;
    p++;
    if ((reg[p]&0x80)==0 && alarmHour(reg[p])!=alarmHour(reg[2])) return false;
    p++;
    if ((reg[p]&0x80)==0) {
        if ((reg[p]&0x40)!=0) {
            if ((reg[p]&7)!=(reg[3]&7)) return false;
        } else if ((reg[p]&0x3F)!=(reg[4]&0x3F)) return false;
    }
    return true;
}
void checkAlarms() {
    if (alarmMatch(7,true)) reg[0x0F]=reg[0x0F]|1;
    if (alarmMatch(11,false)) reg[0x0F]=reg[0x0F]|2;
}
void extClock(bool clkState) {
    if (!clkState) return;
    ticks++;
    phaseClock=(phaseClock+1)&65535;
    if (ticks>=65536) { ticks=0; tickSecond(); checkAlarms(); }
    updateOutputs();
}

void escribirRegistro(uint direccion, uint valor)
{
    if (direccion == 0x0E) {
        // CONV completes immediately in this model.
        reg[direccion] = valor & 0xDF;
        updateOutputs();
        return;
    }
    if (direccion == 0x0F) {
        // OSF and alarm flags can be cleared, not set by writes.
        // EN32kHz is writable; BSY and reserved bits are zero.
        reg[direccion] = (reg[direccion] & valor & 0x83) | (valor & 0x08);
        updateOutputs();
        return;
    }
    if (direccion <= 0x10) reg[direccion]=valor & 0xFF;
    if (direccion == 0) ticks=0;
}

void ponerBitTx()
{
    if (((txDato >> txBit) & 1) != 0) releaseSDA();
    else pullSDA();
}

void comenzarTx()
{
    txDato = reg[pointer & 0xFF];
    if (pointer < 7) txDato = snapshot[pointer];
    txBit = 7;
    bits = 0;
    fase = TRANSMITIR;
    ponerBitTx();
}

void reposo()
{
    fase = ESPERA;
    bits = 0;
    recibido = 0;
    novenoAlto = false;
    releaseSDA();
}

void updateTemperature()
{
    double v = TEMP.getVoltage();
    if (v < 0.0) v = 0.0;
    if (v > 5.0) v = 5.0;
    int q = int(v * 100.0 + 0.5) - 160;
    if (q < 0) q += 1024;
    uint raw = uint(q);
    reg[0x11] = (raw >> 2) & 255;
    reg[0x12] = (raw & 3) << 6;
}

void comenzar()
{
    updateTemperature();
    for (uint i=0; i<7; i++) snapshot[i]=reg[i];
    // El puntero se conserva ante un START repetido.
    fase = RECIBIR;
    bits = 0;
    recibido = 0;
    direccionCorrecta = false;
    direccionLectura = false;
    primerDato = true;
    siguienteEsValor = false;
    iniciarTxTrasAck = false;
    novenoAlto = false;
    releaseSDA();
}

void procesarByte(uint valor)
{
    if (primerDato)
    {
        direccionCorrecta = ((valor >> 1) == 0x68);
        direccionLectura = (valor & 1) != 0;
        iniciarTxTrasAck = direccionCorrecta && direccionLectura;
        primerDato = false;
        siguienteEsValor = false;
    }
    else if (direccionCorrecta && !direccionLectura)
    {
        if (!siguienteEsValor)
        {
            pointer = valor <= 0x12 ? valor : 0;
            siguienteEsValor = true;
        }
        else
        {
            escribirRegistro(pointer, valor);
            pointer = (pointer >= 0x12 ? 0 : pointer + 1);
        }
        iniciarTxTrasAck = false;
    }
    else direccionCorrecta = false;
}

void setup()
{
    // inicializacion en reset().
}

void reset()
{
    SQW.setPinMode(3);
    SQW.setOutState(false);
    SQW.setStateZ(true);
    K32.setPinMode(3);
    K32.setOutState(false);
    K32.setStateZ(true);
    sqwLow=false; k32Low=false; phaseClock=0;
    CLK.setPinMode(1);
    TEMP.setPinMode(1);
    ticks=0;
    SCL.setPinMode(1);
    SDA.setPinMode(3);
    SDA.setOutHighV(5.0);
    SDA.setOutState(false);
    SDA.setStateZ(true);
    procesando = false;
    sdaForzada = false;
    resetRegisters();
    fase = ESPERA;
    bits = 0;
    recibido = 0;
    primerDato = true;
    siguienteEsValor = false;
    iniciarTxTrasAck = false;
    masterConfirmo = false;
    direccionCorrecta = false;
    direccionLectura = false;
    novenoAlto = false;
    oldSCL = SCL.getInpState();
    oldSDA = SDA.getInpState();
    SCL.changeCallBack(element, true);
    SDA.changeCallBack(element, true);
}

void voltChanged()
{
    if (procesando) return;
    procesando = true;
    bool scl = SCL.getInpState();
    bool sda = SDA.getInpState();
    bool subidaSCL = !oldSCL && scl;
    bool bajadaSCL = oldSCL && !scl;
    bool bajadaSDA = oldSDA && !sda;
    bool subidaSDA = !oldSDA && sda;
    oldSCL = scl;  // actualizar ANTES de cambiar SDA.
    oldSDA = sda;
    if (!subidaSCL && !bajadaSCL && scl && !sdaForzada)
    {
        if (bajadaSDA) comenzar();
        else if (subidaSDA) reposo();
    }
    if (fase == RECIBIR)
    {
        if (subidaSCL)
        {
            recibido = ((recibido << 1) | (sda ? 1 : 0)) & 0xFF;
            bits++;
            if (bits == 8) procesarByte(recibido);
        }
        else if (bajadaSCL && bits == 8)
        {
            if (direccionCorrecta)
            {
                fase = ACK_ESCLAVO;
                novenoAlto = false;
                pullSDA();
            }
            else fase = FIN;
        }
    }
    else if (fase == ACK_ESCLAVO)
    {
        if (subidaSCL) novenoAlto = true;
        else if (bajadaSCL && novenoAlto)
        {
            novenoAlto = false;
            fase = FIN;
            releaseSDA();
            if (iniciarTxTrasAck)
            {
                comenzarTx();
            }
            else
            {
                fase = RECIBIR;
                bits = 0;
                recibido = 0;
            }
        }
    }
    else if (fase == TRANSMITIR)
    {
        if (subidaSCL) bits++;
        else if (bajadaSCL)
        {
            if (bits == 8)
            {
                releaseSDA();
                fase = ACK_MASTER;
                novenoAlto = false;
            }
            else if (bits > 0 && bits < 8)
            {
                txBit = 7 - bits;
                ponerBitTx();
            }
        }
    }
    else if (fase == ACK_MASTER)
    {
        if (subidaSCL)
        {
            novenoAlto = true;
            masterConfirmo = !sda;
        }
        else if (bajadaSCL && novenoAlto)
        {
            fase = FIN;
            if (masterConfirmo)
            {
                pointer = (pointer >= 0x12 ? 0 : pointer + 1);
                comenzarTx();
            }
            else releaseSDA();
        }
    }
    procesando = false;
}
