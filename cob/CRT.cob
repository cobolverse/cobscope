       IDENTIFICATION DIVISION.
       PROGRAM-ID. CRT.
      * Lab oscilloscope CRT display pass: phosphor persistence glow,
      * etched graticule crosshairs, subtle scanlines and tube color.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 PHOSPHOR             PIC S9(9) COMP-5 VALUE 1.
          88 PHOS-RANGE        VALUE 1 THRU 3.
       01 GLOW-AMT             COMP-1 VALUE 1.35.
          88 GLOW-RANGE        VALUE 0.0 THRU 3.0.
       LOCAL-STORAGE SECTION.
       01 IX                   PIC S9(9) COMP-5.
       01 IY                   PIC S9(9) COMP-5.
       01 IW                   PIC S9(9) COMP-5.
       01 IH                   PIC S9(9) COMP-5.
       01 DX                   PIC S9(9) COMP-5.
       01 DY                   PIC S9(9) COMP-5.
       01 SX                   PIC S9(9) COMP-5.
       01 SY                   PIC S9(9) COMP-5.
       01 CORE                 COMP-1.
       01 HALO                 COMP-1.
       01 SIG                  COMP-1.
       01 GRID                 COMP-1.
       01 AX                   COMP-1.
       01 AY                   COMP-1.
       01 SCAN                 COMP-1.
       01 UX                   COMP-1.
       01 UY                   COMP-1.
       01 VIG                  COMP-1.
       LINKAGE SECTION.
       01 FRAME.
          05 SCREEN-W          COMP-1.
          05 SCREEN-H          COMP-1.
          05 CLOCK             COMP-1.
       01 BEAM.
          05 B-ROW             OCCURS 4096 TIMES.
             10 B-DOT          OCCURS 4096 TIMES.
                15 B-R         COMP-1.
                15 B-G         COMP-1.
                15 B-B         COMP-1.
                15 B-A         COMP-1.
       01 PIXEL.
          05 PIXEL-X           COMP-1.
          05 PIXEL-Y           COMP-1.
       01 COLOR-OUT.
          05 OUT-R             COMP-1.
          05 OUT-G             COMP-1.
          05 OUT-B             COMP-1.
       PROCEDURE DIVISION USING FRAME BEAM PIXEL COLOR-OUT.
       MAIN-LINE.
           COMPUTE IW = FUNCTION INTEGER(SCREEN-W)
           COMPUTE IH = FUNCTION INTEGER(SCREEN-H)
           COMPUTE IX = FUNCTION INTEGER(PIXEL-X) + 1
           COMPUTE IY = FUNCTION INTEGER(PIXEL-Y) + 1
           MOVE B-R(IY, IX) TO CORE
           MOVE 0 TO HALO
           PERFORM VARYING DY FROM -2 BY 1 UNTIL DY > 2
               PERFORM VARYING DX FROM -2 BY 1 UNTIL DX > 2
                   COMPUTE SX = FUNCTION MAX(1,
                       FUNCTION MIN(IW, IX + DX * 3))
                   COMPUTE SY = FUNCTION MAX(1,
                       FUNCTION MIN(IH, IY + DY * 3))
                   COMPUTE HALO = HALO + B-R(SY, SX) * 0.055
               END-PERFORM
           END-PERFORM
           COMPUTE SIG = FUNCTION MIN(1.6, CORE * 1.15
                       + HALO * GLOW-AMT)
      *    Etched oscilloscope graticule
           COMPUTE UX = PIXEL-X / FUNCTION MAX(1, SCREEN-W)
           COMPUTE UY = PIXEL-Y / FUNCTION MAX(1, SCREEN-H)
           COMPUTE AX = FUNCTION ABS(PIXEL-X - SCREEN-W * 0.5)
           COMPUTE AY = FUNCTION ABS(PIXEL-Y - SCREEN-H * 0.5)
           MOVE 0 TO GRID
           IF FUNCTION ABS(FUNCTION MOD(UX * 10, 1) - 0.5) > 0.485
              OR FUNCTION ABS(FUNCTION MOD(UY * 8, 1) - 0.5) > 0.485
               MOVE 0.08 TO GRID
           END-IF
           IF AX < 1.0 OR AY < 1.0
               MOVE 0.16 TO GRID
           END-IF
           COMPUTE SCAN = 0.94 + 0.06 * FUNCTION SIN(PIXEL-Y * 1.6)
           COMPUTE VIG = 1.0 - 0.65 * ((UX - 0.5) ** 2
                       + (UY - 0.5) ** 2)
           EVALUATE PHOSPHOR
               WHEN 1
      *            P31 oscilloscope green
                   COMPUTE OUT-R = (0.02 + GRID * 0.4 + SIG * 0.28)
                                 * SCAN * VIG
                   COMPUTE OUT-G = (0.05 + GRID * 0.8 + SIG * 1.10)
                                 * SCAN * VIG
                   COMPUTE OUT-B = (0.03 + GRID * 0.5 + SIG * 0.56)
                                 * SCAN * VIG
               WHEN 2
      *            P7 amber persistence
                   COMPUTE OUT-R = (0.04 + GRID * 0.8 + SIG * 1.15)
                                 * SCAN * VIG
                   COMPUTE OUT-G = (0.03 + GRID * 0.5 + SIG * 0.72)
                                 * SCAN * VIG
                   COMPUTE OUT-B = (0.01 + GRID * 0.2 + SIG * 0.16)
                                 * SCAN * VIG
               WHEN OTHER
      *            Cyan lab trace
                   COMPUTE OUT-R = (0.02 + GRID * 0.3 + SIG * 0.24)
                                 * SCAN * VIG
                   COMPUTE OUT-G = (0.04 + GRID * 0.7 + SIG * 0.95)
                                 * SCAN * VIG
                   COMPUTE OUT-B = (0.06 + GRID * 0.9 + SIG * 1.20)
                                 * SCAN * VIG
           END-EVALUATE
           GOBACK.

