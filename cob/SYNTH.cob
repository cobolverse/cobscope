       IDENTIFICATION DIVISION.
       PROGRAM-ID. SYNTH.
      * Stereo oscilloscope synthesizer written in COBOL.
      * Compiled to JavaScript by cobgl and CALLed 48,000 times a
      * second to generate both the audio and the XY phosphor trace.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 PATCH-NO             PIC S9(9) COMP-5 VALUE 2.
          88 PATCH-RANGE       VALUE 1 THRU 4.
       01 BASE-FREQ            COMP-1 VALUE 110.
          88 FREQ-RANGE        VALUE 40 THRU 330.
       01 HARMONIC             COMP-1 VALUE 3.
          88 HARM-RANGE        VALUE 1 THRU 8.
       01 MOD-INDEX            COMP-1 VALUE 0.35.
          88 MOD-RANGE         VALUE 0.0 THRU 2.5.
       01 DETUNE               COMP-1 VALUE 0.4.
          88 DETUNE-RANGE      VALUE 0.0 THRU 4.0.
       LOCAL-STORAGE SECTION.
       01 TAU                  COMP-1.
       01 PH-A                 COMP-1.
       01 PH-B                 COMP-1.
       01 LFO                  COMP-1.
       01 EDGE-T               COMP-1.
       01 EDGE-NO              PIC S9(9) COMP-5.
       01 U                    COMP-1.
       01 X3                   COMP-1.
       01 Y3                   COMP-1.
       01 Z3                   COMP-1.
       01 RX                   COMP-1.
       01 RZ                   COMP-1.
       01 RY                   COMP-1.
       01 CA                   COMP-1.
       01 SA                   COMP-1.
       01 ENV                  COMP-1.
       01 RADIUS               COMP-1.
       01 DIST                 COMP-1.
       LINKAGE SECTION.
       01 CLOCK-IN.
          05 TIME-SEC          COMP-1.
       01 AUDIO-OUT.
          05 OUT-L             COMP-1.
          05 OUT-R             COMP-1.
       PROCEDURE DIVISION USING CLOCK-IN AUDIO-OUT.
       MAIN-LINE.
           MOVE 6.2831853 TO TAU
           EVALUATE PATCH-NO
               WHEN 1
      *            Harmonic Lissajous figure
                   COMPUTE PH-A = TIME-SEC * BASE-FREQ * TAU
                   COMPUTE PH-B = TIME-SEC * (BASE-FREQ * HARMONIC
                                + DETUNE) * TAU
                   COMPUTE LFO = FUNCTION SIN(TIME-SEC * 1.4)
                   COMPUTE OUT-L = 0.65 * FUNCTION SIN(
                       PH-A + MOD-INDEX * FUNCTION SIN(PH-B * 0.5))
                   COMPUTE OUT-R = 0.65 * FUNCTION SIN(
                       PH-B + LFO * 1.2)
               WHEN 2
      *            Rotating 3D wireframe cube encoded as stereo audio
                   COMPUTE EDGE-T = FUNCTION MOD(
                       TIME-SEC * BASE-FREQ * 12.0, 12.0)
                   COMPUTE EDGE-NO = FUNCTION INTEGER(EDGE-T)
                   COMPUTE U = (EDGE-T - EDGE-NO) * 2.0 - 1.0
                   PERFORM CUBE-EDGE
                   COMPUTE CA = FUNCTION COS(TIME-SEC * 0.55)
                   COMPUTE SA = FUNCTION SIN(TIME-SEC * 0.55)
                   COMPUTE RX = X3 * CA - Z3 * SA
                   COMPUTE RZ = X3 * SA + Z3 * CA
                   COMPUTE RY = Y3 * 0.84 + RZ * 0.54
                   COMPUTE RZ = RZ * 0.84 - Y3 * 0.54
                   COMPUTE DIST = 3.1 + RZ * 0.85
                   COMPUTE OUT-L = RX * 1.35 / DIST
                   COMPUTE OUT-R = RY * 1.35 / DIST
               WHEN 3
      *            FM chime arpeggio with stereo quadrature phase
                   COMPUTE PH-A = TIME-SEC * BASE-FREQ * TAU
                   COMPUTE ENV = FUNCTION EXP(
                       -FUNCTION MOD(TIME-SEC * 1.5, 1.0) * 3.2)
                   COMPUTE LFO = FUNCTION SIN(PH-A * HARMONIC)
                               * MOD-INDEX * 2.5 * ENV
                   COMPUTE OUT-L = 0.72 * ENV
                                 * FUNCTION SIN(PH-A + LFO)
                   COMPUTE OUT-R = 0.72 * ENV
                                 * FUNCTION COS(PH-A + LFO + DETUNE)
               WHEN OTHER
      *            Modulated polar rose spiral
                   COMPUTE PH-A = TIME-SEC * BASE-FREQ * TAU
                   COMPUTE LFO = FUNCTION SIN(TIME-SEC * 0.7) * 0.5
                   COMPUTE RADIUS = 0.30 + 0.42 * FUNCTION COS(
                       PH-A * HARMONIC + TIME-SEC * DETUNE * 3.0)
                   COMPUTE OUT-L = RADIUS * FUNCTION COS(
                       PH-A + LFO * MOD-INDEX)
                   COMPUTE OUT-R = RADIUS * FUNCTION SIN(
                       PH-A + LFO * MOD-INDEX)
           END-EVALUATE
           GOBACK.

       CUBE-EDGE.
           EVALUATE EDGE-NO
               WHEN 0
                   MOVE U TO X3
                   MOVE -1 TO Y3
                   MOVE -1 TO Z3
               WHEN 1
                   MOVE 1 TO X3
                   MOVE U TO Y3
                   MOVE -1 TO Z3
               WHEN 2
                   MOVE U TO X3
                   MOVE 1 TO Y3
                   MOVE -1 TO Z3
               WHEN 3
                   MOVE -1 TO X3
                   MOVE U TO Y3
                   MOVE -1 TO Z3
               WHEN 4
                   MOVE U TO X3
                   MOVE -1 TO Y3
                   MOVE 1 TO Z3
               WHEN 5
                   MOVE 1 TO X3
                   MOVE U TO Y3
                   MOVE 1 TO Z3
               WHEN 6
                   MOVE U TO X3
                   MOVE 1 TO Y3
                   MOVE 1 TO Z3
               WHEN 7
                   MOVE -1 TO X3
                   MOVE U TO Y3
                   MOVE 1 TO Z3
               WHEN 8
                   MOVE -1 TO X3
                   MOVE -1 TO Y3
                   MOVE U TO Z3
               WHEN 9
                   MOVE 1 TO X3
                   MOVE -1 TO Y3
                   MOVE U TO Z3
               WHEN 10
                   MOVE 1 TO X3
                   MOVE 1 TO Y3
                   MOVE U TO Z3
               WHEN OTHER
                   MOVE -1 TO X3
                   MOVE 1 TO Y3
                   MOVE U TO Z3
           END-EVALUATE.

