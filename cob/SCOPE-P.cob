       IDENTIFICATION DIVISION.
       PROGRAM-ID. SCOPE-P.
      * Deposits glowing electron beam intensity into the BEAM buffer.
       DATA DIVISION.
       LINKAGE SECTION.
       01 TRACE-DATA.
          05 TRACE-INT         COMP-1.
       01 COLOR-OUT.
          05 OUT-R             COMP-1.
          05 OUT-G             COMP-1.
          05 OUT-B             COMP-1.
          05 OUT-A             COMP-1.
       PROCEDURE DIVISION USING TRACE-DATA COLOR-OUT.
       MAIN-LINE.
           MOVE TRACE-INT TO OUT-R OUT-G OUT-B
           MOVE 1.0 TO OUT-A
           GOBACK.

