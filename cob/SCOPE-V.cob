       IDENTIFICATION DIVISION.
       PROGRAM-ID. SCOPE-V.
      * Reads stereo samples from WAVE-XY and positions the cathode-ray
      * electron beam in either XY vector mode or time-domain sweep.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 GAIN                 COMP-1 VALUE 0.85.
          88 GAIN-RANGE        VALUE 0.2 THRU 1.6.
       LOCAL-STORAGE SECTION.
       01 SEG                  PIC S9(9) COMP-5.
       01 A-IDX                PIC S9(9) COMP-5.
       01 B-IDX                PIC S9(9) COMP-5.
       01 IDX                  PIC S9(9) COMP-5.
       01 DX                   COMP-1.
       01 DY                   COMP-1.
       01 SPEED                COMP-1.
       01 ASPECT               COMP-1.
       LINKAGE SECTION.
       01 FRAME.
          05 SCREEN-W          COMP-1.
          05 SCREEN-H          COMP-1.
          05 VIEW-MODE         COMP-1.
          05 SAMPLE-COUNT      COMP-1.
       01 WAVE-XY.
          05 W-ROW             OCCURS 1 TIMES.
             10 W-PT           OCCURS 1024 TIMES.
                15 W-L         COMP-1.
                15 W-R         COMP-1.
       01 VERTEX.
          05 VERTEX-NO         PIC S9(9) COMP-5.
       01 PLACE.
          05 PLACE-X           COMP-1.
          05 PLACE-Y           COMP-1.
       01 TRACE-DATA.
          05 TRACE-INT         COMP-1.
       PROCEDURE DIVISION USING FRAME WAVE-XY VERTEX PLACE TRACE-DATA.
       MAIN-LINE.
           COMPUTE SEG = VERTEX-NO / 2
           COMPUTE A-IDX = FUNCTION MOD(SEG, 1024) + 1
           COMPUTE B-IDX = FUNCTION MOD(SEG + 1, 1024) + 1
           COMPUTE IDX = FUNCTION MOD(
               SEG + FUNCTION MOD(VERTEX-NO, 2), 1024) + 1
           COMPUTE ASPECT = SCREEN-H / FUNCTION MAX(1, SCREEN-W)
           IF VIEW-MODE < 0.5
      *        XY Vector Scope with Z-axis flyback blanking
               COMPUTE PLACE-X = W-L(1, IDX) * GAIN * ASPECT
               COMPUTE PLACE-Y = W-R(1, IDX) * GAIN
               COMPUTE DX = W-L(1, B-IDX) - W-L(1, A-IDX)
               COMPUTE DY = W-R(1, B-IDX) - W-R(1, A-IDX)
               COMPUTE SPEED = FUNCTION SQRT(DX * DX + DY * DY)
               IF SPEED > 0.14
                   MOVE 0.0 TO TRACE-INT
               ELSE
                   COMPUTE TRACE-INT = FUNCTION MAX(0.32,
                       FUNCTION MIN(1.25, 0.28 / (SPEED * 7.0 + 0.16)))
               END-IF
           ELSE
      *        Time-domain waveform sweep
               COMPUTE PLACE-X = (IDX / FUNCTION MAX(1, SAMPLE-COUNT)
                               * 2.0 - 1.0) * 0.92
               COMPUTE PLACE-Y = W-L(1, IDX) * GAIN * 0.75
               MOVE 0.85 TO TRACE-INT
           END-IF
           GOBACK.
