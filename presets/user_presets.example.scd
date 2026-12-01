/*
    =========================================================================
    diesisRosa - Plantilla de Banco de Presets de Usuario (user_presets.example.scd)
    =========================================================================
    Para crear tu propio banco persistente de sonidos:
    1. Copia este archivo como 'presets/user_presets.scd' (ignorado por Git).
    2. Edita, agrega o modifica tus diccionarios de timbre abajo.
    3. Al arrancar main.scd, diesisRosa lo cargará automáticamente.
    4. Para recargar en caliente sin reiniciar SuperCollider:
       ~diesisRosa.presets.loadBankFromFile(~diesisRosa.dir +/+ "presets/user_presets.scd");

    Parámetros disponibles para motor FM de 3 operadores (\fmVoice):
    - name:       String con el nombre descriptivo del preset.
    - engine:     \fm (motor FM en cascada con Forma Normal de Truax).
    - c, m1, m2:  Ratios de Portadora, Modulador 1 y Modulador 2.
    - i1, i2:     Índices de modulación (Mod1->Carrier, Mod2->Mod1).
    - cDt:        Delay inicial del carrier (segundos).
    - cAt..cRe:   Envolvente DADSR del carrier (Attack, Decay, Sustain 0..1, Release).
    - cCurv:      Curvatura de envolvente del carrier (-8 a +4).
    - m1At..Re:   Envolvente ADSR del Modulador 1.
    - m1Curv:     Curvatura de envolvente del Modulador 1.
    - m2At..Re:   Envolvente ADSR del Modulador 2.
    - m2Curv:     Curvatura de envolvente del Modulador 2.
    - fVib:       Frecuencia del LFO de vibrato (Hz).
    - aVib:       Profundidad del vibrato.
    - tVib:       Tiempo de rampa de entrada del vibrato (segundos).
    =========================================================================
*/

(
    // ---------------------------------------------------------------------
    // 1. Lead Solista Microtonal (armónicos impares y vibrato expresivo)
    // ---------------------------------------------------------------------
    miLeadMicrotonal: (
        name: "Microtonal Soloist Lead",
        engine: \fm,

        // Ratios: C=1, M1=3, M2=5 (estructura armónica impar, carácter cortante)
        c: 1, m1: 3, m2: 5,

        // Índices de modulación
        i1: 3.2,
        i2: 1.8,

        // Envolvente de Amplitud (Portadora / Carrier - DADSR)
        cDt: 0.0,
        cAt: 0.02,
        cDe: 0.6,
        cSu: 0.75,
        cRe: 0.4,
        cCurv: -3,

        // Envolvente de Timbre Mod1 (ADSR)
        m1At: 0.04,
        m1De: 0.8,
        m1Su: 0.45,
        m1Re: 0.35,
        m1Curv: -4,

        // Envolvente de Timbre Mod2 (ADSR - transitorio de articulación)
        m2At: 0.01,
        m2De: 0.25,
        m2Su: 0.15,
        m2Re: 0.2,
        m2Curv: -5,

        // Vibrato expresivo retardado
        fVib: 5.5,
        aVib: 0.8,
        tVib: 0.6
    ),

    // ---------------------------------------------------------------------
    // 2. Sub-Bajo Profundo Microtonal (ataque percusivo y cuerpo sólido)
    // ---------------------------------------------------------------------
    miBajoSub: (
        name: "Deep Sub Bass FM",
        engine: \fm,

        // Ratios: C=1, M1=0.5 (sub-octava), M2=1 (refuerzo de ataque)
        c: 1, m1: 0.5, m2: 1,

        // Índices de modulación
        i1: 2.4,
        i2: 1.2,

        // Envolvente de Amplitud (Portadora / Carrier - DADSR)
        cDt: 0.0,
        cAt: 0.005,
        cDe: 0.8,
        cSu: 0.35,
        cRe: 0.25,
        cCurv: -4,

        // Envolvente Mod1 (Cuerpo del bajo)
        m1At: 0.005,
        m1De: 0.5,
        m1Su: 0.2,
        m1Re: 0.2,
        m1Curv: -4,

        // Envolvente Mod2 (Transitorio inicial)
        m2At: 0.001,
        m2De: 0.1,
        m2Su: 0.0,
        m2Re: 0.1,
        m2Curv: -6,

        // Sin vibrato para estabilidad tonal en el registro grave
        fVib: 0, aVib: 0, tVib: 0
    ),

    // ---------------------------------------------------------------------
    // 3. Pad Galáctico Atmosférico (evolución lenta y batimiento interno)
    // ---------------------------------------------------------------------
    miPadGalactico: (
        name: "Galactic Shimmer Pad",
        engine: \fm,

        // Ratios micro-desafinados para generar batimiento acústico interno
        c: 1, m1: 2.007, m2: 0.7071,

        // Índices de modulación
        i1: 1.6,
        i2: 2.2,

        // Envolvente de Amplitud (Portadora / Carrier - DADSR)
        cDt: 0.05,
        cAt: 1.5,
        cDe: 2.0,
        cSu: 0.85,
        cRe: 3.5,
        cCurv: -2,

        // Envolvente Mod1 (Apertura tímbrica progresiva)
        m1At: 2.0,
        m1De: 1.8,
        m1Su: 0.6,
        m1Re: 3.0,
        m1Curv: -2,

        // Envolvente Mod2 (Ondulación espectral continua)
        m2At: 1.2,
        m2De: 2.5,
        m2Su: 0.5,
        m2Re: 2.8,
        m2Curv: -2,

        // Vibrato espacial amplio y lento
        fVib: 3.8,
        aVib: 1.4,
        tVib: 1.2
    )
);
