/*
    diesisRosa - Presets Canónicos Yamaha DX7
    Parches reales de 6 operadores (modulación de fase + feedback) adaptados a síntesis microtonal.
*/

(
    // 1. E.PIANO 1 (Algoritmo 5: 3 pares portador-modulador; Op6 en 14x para el transitorio metálico)
    dx7EPIANO: (
        name: "Yamaha DX7 E.PIANO 1 (Rom 1A)",
        engine: \dx7,
        algorithm: 5,
        feedback: 3.0,
        ratios: [1.0, 1.0, 1.0, 1.0, 1.0, 14.0],
        levels: [99, 78, 92, 74, 88, 76],
        detunes: [0.0, 0.3, 0.0, -0.4, 0.0, 0.8],
        attacks: [0.004, 0.002, 0.006, 0.003, 0.002, 0.001],
        decays: [2.2, 1.1, 1.8, 0.9, 1.2, 0.18],
        sustains: [0.18, 0.12, 0.15, 0.08, 0.05, 0.0],
        releases: [1.1, 0.8, 1.0, 0.7, 0.8, 0.15],
        curves: [-3, -4, -3, -4, -4, -6],
        fVib: 4.8, aVib: 0.4, tVib: 0.8
    ),

    // 2. BASS 1 (Algoritmo 1: bajo seco y percusivo de 6 operadores)
    dx7BASS1: (
        name: "Yamaha DX7 BASS 1",
        engine: \dx7,
        algorithm: 1,
        feedback: 5.0,
        ratios: [0.5, 0.5, 1.0, 1.0, 2.0, 1.0],
        levels: [99, 84, 88, 80, 72, 68],
        detunes: [0.0, -0.5, 0.0, 0.4, 0.0, 0.0],
        attacks: [0.002, 0.002, 0.003, 0.002, 0.001, 0.001],
        decays: [0.75, 0.45, 0.6, 0.35, 0.22, 0.15],
        sustains: [0.1, 0.05, 0.08, 0.02, 0.0, 0.0],
        releases: [0.35, 0.25, 0.3, 0.2, 0.15, 0.12],
        curves: [-4, -5, -4, -5, -6, -6],
        fVib: 0.0, aVib: 0.0, tVib: 0.0
    ),

    // 3. TUB BELLS (Algoritmo 1: campanas tubulares inarmónicas del banco ROM 1A)
    dx7TUBBELLS: (
        name: "Yamaha DX7 TUB BELLS",
        engine: \dx7,
        algorithm: 1,
        feedback: 4.0,
        ratios: [1.0, 3.47, 1.0, 1.41, 2.76, 5.14],
        levels: [99, 86, 94, 82, 74, 65],
        detunes: [0.0, 0.6, -0.8, 0.4, -0.3, 0.0],
        attacks: [0.002, 0.001, 0.002, 0.001, 0.001, 0.001],
        decays: [3.5, 1.6, 3.0, 1.2, 0.7, 0.35],
        sustains: [0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
        releases: [3.5, 1.6, 3.0, 1.2, 0.7, 0.35],
        curves: [-4, -6, -4, -6, -7, -8],
        fVib: 0.0, aVib: 0.0, tVib: 0.0
    ),

    // 4. MARIMBA (Algoritmo 8: percusión melódica con transitorio de mazo)
    dx7MARIMBA: (
        name: "Yamaha DX7 MARIMBA",
        engine: \dx7,
        algorithm: 8,
        feedback: 2.0,
        ratios: [1.0, 4.0, 1.0, 2.0, 10.0, 1.0],
        levels: [99, 82, 90, 70, 76, 60],
        detunes: [0.0, 0.0, 0.2, 0.0, 0.0, 0.0],
        attacks: [0.001, 0.001, 0.001, 0.001, 0.001, 0.001],
        decays: [0.8, 0.25, 0.6, 0.18, 0.08, 0.06],
        sustains: [0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
        releases: [0.8, 0.25, 0.6, 0.18, 0.08, 0.06],
        curves: [-6, -8, -6, -8, -9, -9],
        fVib: 0.0, aVib: 0.0, tVib: 0.0
    ),

    // 5. BRASS 1 (Algoritmo 1: conjunto de metales brillante característico de los 80s)
    dx7BRASS1: (
        name: "Yamaha DX7 BRASS 1",
        engine: \dx7,
        algorithm: 1,
        feedback: 6.0,
        ratios: [1.0, 1.0, 1.0, 1.0, 1.0, 2.0],
        levels: [99, 84, 94, 82, 76, 70],
        detunes: [0.0, 0.4, -0.6, 0.5, -0.4, 0.0],
        attacks: [0.08, 0.12, 0.09, 0.13, 0.10, 0.07],
        decays: [0.6, 0.5, 0.55, 0.45, 0.35, 0.3],
        sustains: [0.65, 0.55, 0.6, 0.5, 0.4, 0.3],
        releases: [0.45, 0.4, 0.45, 0.35, 0.3, 0.25],
        curves: [-2, -2, -2, -3, -3, -3],
        fVib: 5.5, aVib: 0.8, tVib: 0.5
    )
);
