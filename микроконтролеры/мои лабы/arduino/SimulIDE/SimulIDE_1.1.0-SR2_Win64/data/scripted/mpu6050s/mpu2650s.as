// MPU2650S - DEFRAN26
// PRUEBA I2C: AX AY AZ TEMP GX GY GZ (0x3B A 0x48)
// TEMP: 0 V = -40.0 C, 5 V = +85.0 C; registro RAW MPU6050
// Incluye escrituras simples y lectura secuencial con ACK del maestro.
// INT: interrupcion MOTION enclavada por cambios en los 6 ejes.
// XDA: HIGH cuando el MPU mantiene SDA bajo para enviar ACK.
// MOTION se comprueba al tomar cada muestra de 14 bytes por I2C.

IoPin@ SCL  = component.getPin("SCL");
IoPin@ SDA  = component.getPin("SDA");
IoPin@ AD0  = component.getPin("AD0");
IoPin@ INTP = component.getPin("INT");
IoPin@ XDA  = component.getPin("XDA");
IoPin@ AX   = component.getPin("AX");
IoPin@ AY   = component.getPin("AY");
IoPin@ AZ   = component.getPin("AZ");
IoPin@ GX   = component.getPin("GX");
IoPin@ GY   = component.getPin("GY");
IoPin@ GZ   = component.getPin("GZ");
IoPin@ TEMP = component.getPin("TEMP");
const int ESPERA     = 0;
const int RECIBIR    = 1;
const int ACK_ESCLAVO = 2;
const int TRANSMITIR = 3;
const int ACK_MASTER = 4;
const int FIN        = 5;
int fase = ESPERA;
int bits = 0;
uint recibido = 0;
uint puntero = 0;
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
array<uint> registros(128, 0);
// Deteccion MOTION: el umbral MOT_THR se expresa en pasos de 128 cuentas.
// Se compara cada muestra con la inmediatamente anterior; TEMP no interviene.
array<int> muestraAnterior(6, 0);
bool muestraInicializada = false;

void liberarSDA()
{
    sdaForzada = false;
    SDA.setStateZ(true);
}

void bajarSDA()
{
    sdaForzada = true;
    SDA.setOutState(false);
    SDA.setStateZ(false);
}

int convertir16(double v)
{
    if (v < 0.0) v = 0.0;
    if (v > 5.0) v = 5.0;
    int n = int((v / 5.0) * 65535.0 - 32768.0);
    if (n < -32768) n = -32768;
    if (n > 32767) n = 32767;
    return n;
}

// Temperatura simulada: registro RAW = (T - 36.53) * 340.
// 0 V -> -40 C, 5 V -> +85 C.
int convertirTemperatura(double v)
{
    if (v < 0.0) v = 0.0;
    if (v > 5.0) v = 5.0;
    double raw = (v * 25.0 - 40.0 - 36.53) * 340.0;
    return int(raw >= 0.0 ? raw + 0.5 : raw - 0.5);
}

void guardar16(uint dir, int valor)
{
    uint n = uint(valor) & 0xFFFF;
    registros[dir] = (n >> 8) & 0xFF;
    registros[dir + 1] = n & 0xFF;
}

void actualizarSensores()
{
    // PWR_MGMT_1 bit SLEEP: no actualizar mientras duerme.
    if ((registros[0x6B] & 0x40) != 0) return;

    array<int> muestra(6, 0);
    muestra[0] = convertir16(AX.getVoltage());
    muestra[1] = convertir16(AY.getVoltage());
    muestra[2] = convertir16(AZ.getVoltage());
    muestra[3] = convertir16(GX.getVoltage());
    muestra[4] = convertir16(GY.getVoltage());
    muestra[5] = convertir16(GZ.getVoltage());

    // El primer conjunto establece la referencia sin provocar interrupcion.
    if (muestraInicializada && (registros[0x38] & 0x40) != 0)
    {
        int umbral = int(registros[0x1F]) * 128;
        if (umbral < 1) umbral = 1;
        bool movimiento = false;
        for (uint i = 0; i < 6; i++)
        {
            int diferencia = muestra[i] - muestraAnterior[i];
            if (diferencia < 0) diferencia = -diferencia;
            if (diferencia >= umbral) movimiento = true;
        }
        if (movimiento)
        {
            registros[0x3A] |= 0x40; // MOT_INT
            INTP.setOutState(true); // Enclavada hasta leer INT_STATUS
        }
    }
    for (uint i = 0; i < 6; i++) muestraAnterior[i] = muestra[i];
    muestraInicializada = true;

    guardar16(0x3B, muestra[0]);
    guardar16(0x3D, muestra[1]);
    guardar16(0x3F, muestra[2]);
    guardar16(0x41, convertirTemperatura(TEMP.getVoltage()));
    guardar16(0x43, muestra[3]);
    guardar16(0x45, muestra[4]);
    guardar16(0x47, muestra[5]);
}

uint leerRegistro(uint direccion)
{
    direccion &= 0x7F;
    if (direccion == 0x75) return 0x68;
    uint valor = registros[direccion];
    if (direccion == 0x3A)
    {
        registros[0x3A] = 0;
        INTP.setOutState(false);
    }
    return valor;
}

void escribirRegistro(uint direccion, uint valor)
{
    direccion &= 0x7F;
    if (direccion == 0x75) return;
    if (direccion >= 0x3B && direccion <= 0x48) return;
    registros[direccion] = valor & 0xFF;
    if (direccion == 0x38 && (valor & 0x40) == 0)
    {
        registros[0x3A] &= 0xBF;
        INTP.setOutState(false);
    }
    if (direccion == 0x6B && (valor & 0x80) != 0)
    {
        registros[0x6B] = 0x40;
    }
}

void ponerBitTx()
{
    bool uno = ((txDato >> txBit) & 1) != 0;
    if (uno) liberarSDA();
    else bajarSDA();
}

void comenzarTx()
{
    // Captura coherente al comenzar una lectura de los 14 bytes.
    if (puntero == 0x3B) actualizarSensores();
    txDato = leerRegistro(puntero);
    txBit = 7;
    bits = 0;
    fase = TRANSMITIR;
    ponerBitTx(); // SCL esta LOW tras terminar ACK de direccion.
}

void reposo()
{
    fase = ESPERA;
    bits = 0;
    recibido = 0;
    novenoAlto = false;
    XDA.setOutState(false);
    liberarSDA();
}

void comenzar()
{
    // Conserva puntero para START repetido.
    fase = RECIBIR;
    bits = 0;
    recibido = 0;
    direccionCorrecta = false;
    direccionLectura = false;
    primerDato = true;
    siguienteEsValor = false;
    iniciarTxTrasAck = false;
    novenoAlto = false;
    XDA.setOutState(false);
    liberarSDA();
}

void procesarByte(uint valor)
{
    if (primerDato)
    {
        uint esperada = AD0.getInpState() ? 0x69 : 0x68;
        direccionCorrecta = ((valor >> 1) == esperada);
        direccionLectura = ((valor & 1) != 0);
        iniciarTxTrasAck = direccionCorrecta && direccionLectura;
        primerDato = false;
    }
    else
    {
        // Primer byte de datos: puntero; siguientes bytes: valor(es).
        if (!siguienteEsValor)
        {
            puntero = valor & 0x7F;
            siguienteEsValor = true;
            if (puntero >= 0x3B && puntero <= 0x48)
                actualizarSensores();
        }
        else
        {
            escribirRegistro(puntero, valor);
            puntero = (puntero + 1) & 0x7F;
        }
        direccionCorrecta = true;
        iniciarTxTrasAck = false;
    }
}

void setup()
{
}

void reset()
{
    SCL.setPinMode(1);
    AD0.setPinMode(1);
    AX.setPinMode(1);
    AY.setPinMode(1);
    AZ.setPinMode(1);
    GX.setPinMode(1);
    GY.setPinMode(1);
    GZ.setPinMode(1);
    TEMP.setPinMode(1);
    SDA.setPinMode(3);
    SDA.setOutHighV(5.0);
    SDA.setOutState(false);
    SDA.setStateZ(true);

    INTP.setPinMode(3);
    INTP.setOutHighV(3.3);
    INTP.setOutState(false);
    XDA.setPinMode(3);
    XDA.setOutHighV(3.3);
    XDA.setOutState(false);

    procesando = false;
    sdaForzada = false;
    for (uint i = 0; i < 128; i++) registros[i] = 0;
    registros[0x6B] = 0x40; // Estado inicial: dormido
    registros[0x75] = 0x68;
    registros[0x1F] = 8; // MOT_THR por defecto: 1024 cuentas
    registros[0x38] = 0; // INT_ENABLE
    registros[0x3A] = 0; // INT_STATUS
    muestraInicializada = false;
    puntero = 0;
    primerDato = true;
    siguienteEsValor = false;
    iniciarTxTrasAck = false;
    masterConfirmo = false;
    fase = ESPERA;
    bits = 0;
    recibido = 0;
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
    // Preservar la tecnica que hizo funcionar el ACK.
    oldSCL = scl;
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
            // Preparar ACK inmediatamente despues del octavo bit.
            if (direccionCorrecta)
            {
                fase = ACK_ESCLAVO;
                novenoAlto = false;
                XDA.setOutState(true);
                bajarSDA();
            }
            else
            {
                fase = FIN;
            }
        }
    }
    else if (fase == ACK_ESCLAVO)
    {
        if (subidaSCL) novenoAlto = true;
        else if (bajadaSCL && novenoAlto)
        {
            novenoAlto = false;
            fase = FIN; // Antes de modificar SDA, igual que ACK probado.
            liberarSDA();
            XDA.setOutState(false);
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
        if (subidaSCL)
        {
            bits++;
        }
        else if (bajadaSCL)
        {
            if (bits == 8)
            {
                // Tras transmitir los 8 bits, liberar para ACK del master.
                liberarSDA();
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
            masterConfirmo = !sda; // ACK: LOW; NACK: HIGH
        }
        else if (bajadaSCL && novenoAlto)
        {
            fase = FIN;
            if (masterConfirmo)
            {
                puntero = (puntero + 1) & 0x7F;
                comenzarTx(); // SCL ya esta en LOW
            }
            else
            {
                liberarSDA();
            }
        }
    }

    // No actualizar oldSCL/oldSDA a partir de las salidas propias.
    procesando = false;
}
