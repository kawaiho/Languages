CREATE OR REPLACE PACKAGE C_X9106Q AS
/*********************************************************
  タイプ : パッケージ
  機能   : 部品表逆展開(範囲指定)
  概要   : 指定品番について、部品表逆展開を行う。
           Glovia標準の多段階逆展開モジュールに以下の機能を
           追加する。
      　　　①ダミー品目の透過指定（DMY_PASS='Y'：透過する）
　　　      ②展開レベルの指定（ML='S'：１段階、'M'：多段階）
            ③指定された範囲内で有効なBOM情報を展開する。
            ・P_EFFBEG,P_EFFENDは必ず指定する事
            ・P_EFFBEG <= P_EFFENDの範囲で指定する事
  名前   : C_X9106Q
  履歴   :
    2010-03-01  Fjcl)Shige  流用新規作成（流用元：U_MLWU）
    2010-05-06  Fjcl)N.Ito  A-IT12-094対応（ダミー透過時の構成数加味対応）
*********************************************************/
PROCEDURE U_MLWU(
P_PROCESS_ID     S_MLBOM.PROCESS_ID%TYPE,
P_CCN            CCN.CCN%TYPE,
P_ITEM           BOM.ITEM%TYPE,
P_REVISION       BOM.REVISION%TYPE,
P_BCR_TYPE       BOM.BCR_TYPE%TYPE,
/* 2010/03/17 Fjcl)Shige MOD-START */
--P_EFFDATE        DATE,
P_EFFBEG         DATE,
P_EFFEND         DATE,
/* 2010/03/17 Fjcl)Shige MOD-END */
P_END            VARCHAR2,
P_EXCL_PROFORMA  VARCHAR2,
/* 2010/03/01 Fjcl)Shige MOD-START */
--P_EXCL_GENITEM   VARCHAR2);
               P_EXCL_GENITEM                  VARCHAR2,
               P_DMY_PASS                      VARCHAR2,
               P_ML                            VARCHAR2);
/* 2010/03/01 Fjcl)Shige MOD-END */

PROCEDURE HIER_EXP(P_H_PROCESS_ID                   S_MLT.PROCESS_ID%TYPE,
       P_H_CCN                          CCN.CCN%TYPE,
       P_H_ITEM                         BOM.ITEM%TYPE,
       P_H_REV                          BOM.REVISION%TYPE,
       P_H_EXCL_PROFORMA                VARCHAR2,
       P_H_TAIL IN                      NUMBER,
       P_H_CURRENT                      NUMBER,
       P_HO_TAIL OUT                    NUMBER,
       P_HO_CURRENT OUT                 NUMBER,
       P_COMP_SEQ OUT                   NUMBER);

PROCEDURE GET_MLT_SEQ(P_PROCESS_ID IN S_MLT.PROCESS_ID%TYPE,
          P_LAST_READ_SEQ IN OUT NUMBER);

END C_X9106Q;
/

CREATE OR REPLACE PACKAGE BODY C_X9106Q IS

PROCEDURE U_MLWU(
P_PROCESS_ID     S_MLBOM.PROCESS_ID%TYPE,
P_CCN            CCN.CCN%TYPE,
P_ITEM           BOM.ITEM%TYPE,
P_REVISION       BOM.REVISION%TYPE,
P_BCR_TYPE       BOM.BCR_TYPE%TYPE,
/* 2010/03/17 Fjcl)Shige MOD-START */
--P_EFFDATE        DATE,
P_EFFBEG         DATE,
P_EFFEND         DATE,
/* 2010/03/17 Fjcl)Shige MOD-END */
P_END            VARCHAR2,
P_EXCL_PROFORMA  VARCHAR2,
/* 2010/03/01 Fjcl)Shige MOD-START */
--P_EXCL_GENITEM   VARCHAR2) IS
                 P_EXCL_GENITEM   VARCHAR2,
                 P_DMY_PASS       VARCHAR2,
                 P_ML             VARCHAR2
                 ) IS
/* 2010/03/01 Fjcl)Shige MOD-END */

S_CURRENT          NUMBER;
S_TAIL             NUMBER;
S_NEXT_LEVEL       NUMBER;
S_COMP_SEQ         NUMBER;
S_KEY_1            S_MLBOM.SML_BOM_KEY%TYPE;
S_START            NUMBER;
S_END              NUMBER;
PART1              S_MLBOM.SML_BOM_KEY%TYPE;
PART2              S_MLBOM.SML_BOM_KEY%TYPE;
PART3              S_MLBOM.SML_BOM_KEY%TYPE;
/* 2010/03/17 Fjcl)Shige MOD-START */
--S_EFFDATE          DATE;
S_EFFBEG         DATE;
S_EFFEND         DATE;
/* 2010/03/17 Fjcl)Shige MOD-END */
S_CUR              S_MLT%ROWTYPE;
S_TEMP_NEXT        S_MLT.NEXT%TYPE;
V_ITM_DESC         item.description%type;
V_MASTSCHED        ITEM_CCN.MASTSCHED%TYPE;
V_PHANTOM          ITEM_CCN.PHANTOM%TYPE;
V_PLANNED          ITEM_CCN.PLANNED%TYPE;
V_PRP              ITEM_CCN.PRP%TYPE;
V_LAST_READ_SEQ    NUMBER;

/* 2010/03/01 Fjcl)Shige ADD-START */
V_LVL_COUNT        NUMBER;
V2_DESCRIPTION     ITEM.DESCRIPTION%TYPE;
V2_PHANTOM         ITEM_CCN.PHANTOM%TYPE;
V2_PLANNED         ITEM_CCN.PLANNED%TYPE;
V2_MASTSCHED       ITEM_CCN.MASTSCHED%TYPE;
V2_PRP             ITEM_CCN.PRP%TYPE;
/* 2010/03/01 Fjcl)Shige ADD-END */


/* 2010/03/17 Fjcl)Shige MOD-START */
--CURSOR BOM_CUR(B_CCN CCN.CCN%TYPE,B_BCR_TYPE BOM.BCR_TYPE%TYPE,B_ITEM BOM.ITEM%TYPE,B_REVISION BOM.REVISION%TYPE,B_EFFDATE DATE,
--B_LVL NUMBER,B_BCR_ALT BOM.BCR_ALT%TYPE)
--IS
CURSOR BOM_CUR(B_CCN CCN.CCN%TYPE,B_BCR_TYPE BOM.BCR_TYPE%TYPE,B_ITEM BOM.ITEM%TYPE,B_REVISION BOM.REVISION%TYPE,B_EFFBEG DATE,B_EFFEND DATE,
B_LVL NUMBER,B_BCR_ALT BOM.BCR_ALT%TYPE)
IS
/* 2010/03/17 Fjcl)Shige MOD-END */
/* 2010/03/01 Fjcl)Shige MOD-START */
--SELECT B.ITEM,B.REVISION,B.ALT_COMP,B.COMP_QTY,B.BCR_ALT,C.DESCRIPTION,D.PHANTOM,
--D.PLANNED,D.MASTSCHED,D.PRP
--FROM BOM B, ITEM C, ITEM_CCN D
--WHERE
--(B.CCN = B_CCN) AND
--(B.COMP_ITEM = B_ITEM) AND
--(B.COMP_REV = B_REVISION) AND
--(B.BCR_TYPE = B_BCR_TYPE) AND
--(C.ITEM = B.ITEM) AND
--(C.REVISION = B.REVISION) AND
--(D.CCN = B_CCN) AND
--(D.ITEM = B.ITEM) AND
--(D.REVISION = B.REVISION) AND
--(B_LVL = 0 OR (B_BCR_ALT = B.ALT_COMP)) AND
--(B_EFFDATE IS NULL OR ((B.EFFBEG IS NULL OR B.EFFBEG <= B_EFFDATE) AND (B.EFFEND IS NULL OR B.EFFEND >= B_EFFDATE)))
--ORDER BY B.BOM_USEQ;
  SELECT      B.ITEM,
              B.REVISION,
              B.ALT_COMP,
              B.COMP_QTY,
              B.BCR_ALT
  FROM        BOM B
  WHERE
  (B.CCN = B_CCN) AND
  (B.COMP_ITEM = B_ITEM) AND
  (B.COMP_REV = B_REVISION) AND
  (B.BCR_TYPE = B_BCR_TYPE) AND
  (B_LVL = 0 OR (B_BCR_ALT = B.ALT_COMP)) AND
/* 2010/03/17 Fjcl)Shige MOD-START */
--  (B_EFFDATE IS NULL OR ((B.EFFBEG IS NULL OR B.EFFBEG <= B_EFFDATE) AND (B.EFFEND IS NULL OR B.EFFEND >= B_EFFDATE)))
    (NOT(((B.EFFBEG IS NOT NULL AND B.EFFBEG > B_EFFEND) OR (B.EFFEND IS NOT NULL AND B.EFFEND < B_EFFBEG))))
/* 2010/03/17 Fjcl)Shige MOD-END */
  ORDER BY B.BOM_USEQ;
/* 2010/03/01 Fjcl)Shige MOD-END */

/* 2010/03/01 Fjcl)Shige ADD-START */
CURSOR MLBOM_CUR (
                H_PROCESS_ID       S_MLT.PROCESS_ID%TYPE,
                H_LVL_             S_MLT.LVL_%TYPE
                )IS
SELECT    A.PROCESS_ID,
          A.SML_BOM_KEY,
          A.LVL_,
          A.PHANTOM
FROM      S_MLBOM A
WHERE     (A.PROCESS_ID = H_PROCESS_ID)
      AND (A.LVL_ = H_LVL_);
/* 2010/03/01 Fjcl)Shige ADD-END */

BEGIN

DELETE S_MLT WHERE PROCESS_ID = P_PROCESS_ID;

/* 2010/03/01 Fjcl)Shige DEL-START */
--COMMIT;
/* 2010/03/01 Fjcl)Shige DEL-END */

/* 2010/03/17 Fjcl)Shige MOD-START */
--IF P_EFFDATE = TO_DATE('01011800','MMDDYYYY') THEN
--  S_EFFDATE := NULL;
--ELSE
--  S_EFFDATE := P_EFFDATE;
--END IF;
IF P_EFFBEG = TO_DATE('01011800','MMDDYYYY') THEN
  S_EFFBEG := NULL;
ELSE
  S_EFFBEG := P_EFFBEG;
END IF;
S_EFFEND := P_EFFEND;
/* 2010/03/17 Fjcl)Shige MOD-END */

SELECT X.DESCRIPTION,Y.MASTSCHED,Y.PHANTOM,Y.PLANNED,Y.PRP
INTO V_ITM_DESC,V_MASTSCHED,V_PHANTOM,V_PLANNED,V_PRP FROM ITEM X, ITEM_CCN Y
WHERE X.ITEM = P_ITEM AND
      X.REVISION = P_REVISION AND
      Y.CCN = P_CCN AND
      Y.ITEM = P_ITEM AND
      Y.REVISION = P_REVISION;

INSERT INTO S_MLT(PROCESS_ID,S_MLT_SEQ,KEY,ITEM,REVISION,ALT,BCR_ALT,LVL_,QTY,ASSEM,MANUAL,COST,MAKE,
EFFBEG,  EFFEND,NEXT,DESC_,FEATURE_ID,GRP_ID,GRP_REV,MASTSCHED,MODEL_ID,PHANTOM,PLANNED,PROFORMA,PRP,
GEN_ITEM,ITM_SRCE_ITEM,ITM_SRCE_REV,SELECTION,SEL_RULE_NAME)
/* 2010/05/06 Fjcl)N.Ito DEL-START */
--VALUES(P_PROCESS_ID,'0000001',' ',P_ITEM,P_REVISION,' ',' ',0,0,' ',' ',0,' ',
/* 2010/05/06 Fjcl)N.Ito DEL-END */
/* 2010/05/06 Fjcl)N.Ito ADD-START */
VALUES(P_PROCESS_ID,'0000001',' ',P_ITEM,P_REVISION,' ',' ',0,1,' ',' ',0,' ',
/* 2010/05/06 Fjcl)N.Ito ADD-END */

NULL,NULL,' ',V_ITM_DESC,' ',' ',' ',V_MASTSCHED,' ',V_PHANTOM,V_PLANNED,' ',V_PRP,' ',' ',' ',' ',' ');

S_CURRENT := 0;
S_TAIL := 1;
V_LAST_READ_SEQ := 0;

WHILE S_TAIL > S_CURRENT LOOP
    BEGIN
    S_CURRENT := S_CURRENT + 1;
    GET_MLT_SEQ(P_PROCESS_ID,V_LAST_READ_SEQ);
    --  dbms_output.put_line('last seq = ' || v_last_read_seq);
    SELECT * INTO S_CUR FROM S_MLT WHERE (PROCESS_ID = P_PROCESS_ID) AND
    (S_MLT_SEQ = LPAD(TO_CHAR(V_LAST_READ_SEQ),7,0));

    IF S_CUR.LVL_ > 32 THEN EXIT; END IF;
    S_NEXT_LEVEL := S_CUR.LVL_ + 1;
    S_COMP_SEQ := 0;
    S_KEY_1 := S_CUR.KEY;
    S_START := S_CUR.LVL_ * 4 + 1;
    S_END := S_START + 3;
    S_TEMP_NEXT := ' ';
    -- dbms_output.put_line('pitem = ' || s_cur.item);
    IF S_CUR.PROFORMA IS NULL OR S_CUR.PROFORMA = ' ' THEN

    IF P_EXCL_PROFORMA IS NULL OR P_EXCL_PROFORMA = ' ' THEN
    -- dbms_output.put_line('tail = ' || s_tail || ' current = ' || s_current);
    HIER_EXP(P_PROCESS_ID,P_CCN,S_CUR.ITEM,S_CUR.REVISION,P_EXCL_PROFORMA,S_TAIL,V_LAST_READ_SEQ,S_TAIL,S_CURRENT,S_COMP_SEQ);
    -- dbms_output.put_line('o tail = ' || s_tail || ' o current = ' || s_current);
    IF S_TAIL = S_CURRENT THEN
       S_CURRENT := S_CURRENT - 1;
    END IF;
    END IF;

/* 2010/03/17 Fjcl)Shige MOD-START */
--    FOR BM IN BOM_CUR(P_CCN,P_BCR_TYPE,S_CUR.ITEM,S_CUR.REVISION,
--         S_EFFDATE,S_CUR.LVL_,S_CUR.BCR_ALT)LOOP
    FOR BM IN BOM_CUR(P_CCN,P_BCR_TYPE,S_CUR.ITEM,S_CUR.REVISION,
         S_EFFBEG,S_EFFEND,S_CUR.LVL_,S_CUR.BCR_ALT)LOOP
/* 2010/03/17 Fjcl)Shige MOD-END */

          S_COMP_SEQ := S_COMP_SEQ + 1;
          S_TAIL := S_TAIL + 1;

          IF S_START = 1 THEN
              PART1 := NULL;
          ELSE
              PART1 := SUBSTR(S_KEY_1,1,S_START - 1);
          END IF;
          PART2 := LPAD(S_COMP_SEQ,4,'0');
          PART3 := SUBSTR(S_KEY_1,S_END + 1);
          S_KEY_1 := PART1 || PART2 || PART3;
          -- dbms_output.put_line('s_key = ' || s_key_1);
          -- dbms_output.put_line('item = ' || bm.item);
          -- dbms_output.put_line('seq = ' || s_tail);
/* 2010/03/01 Fjcl)Shige ADD-START */
          BEGIN
            select C.DESCRIPTION,
                   D.PHANTOM,
                   D.PLANNED,
                   D.MASTSCHED,
                   D.PRP
              into V2_DESCRIPTION,
                   V2_PHANTOM,
                   V2_PLANNED,
                   V2_MASTSCHED,
                   V2_PRP
              from ITEM_CCN D,
                   ITEM C
             where (C.ITEM = BM.ITEM)
               and (C.REVISION = BM.REVISION)
               and (D.CCN = P_CCN)
               and (D.ITEM = C.ITEM)
               and (D.REVISION = C.REVISION);
          EXCEPTION
            WHEN NO_DATA_FOUND THEN
              V2_DESCRIPTION := ' ';
              V2_PHANTOM     := ' ';
              V2_PLANNED     := ' ';
              V2_MASTSCHED   := ' ';
              V2_PRP         := ' ';
          END;
/* 2010/03/01 Fjcl)Shige ADD-END */
/* 2010/03/01 Fjcl)Shige MOD-START */
--          INSERT INTO S_MLT(PROCESS_ID,S_MLT_SEQ,KEY,ITEM,REVISION,ALT,BCR_ALT,LVL_,QTY,ASSEM,MANUAL,COST,
--          MAKE,EFFBEG,EFFEND,NEXT,DESC_,FEATURE_ID,GRP_ID,GRP_REV,MASTSCHED,MODEL_ID,PHANTOM,PLANNED,PROFORMA,PRP,
--          GEN_ITEM,ITM_SRCE_ITEM,ITM_SRCE_REV,SELECTION,SEL_RULE_NAME)
--          VALUES(P_PROCESS_ID,LPAD(TO_CHAR(S_TAIL),7,0),S_KEY_1,BM.ITEM,BM.REVISION,BM.ALT_COMP,
--          BM.BCR_ALT,S_NEXT_LEVEL,BM.COMP_QTY,' ',' ',0,' ',NULL,NULL,' ',BM.DESCRIPTION,' ',' ',' ',BM.MASTSCHED,' ',
--          BM.PHANTOM,BM.PLANNED,' ',BM.PRP,' ',' ',' ',' ',' ');
          INSERT INTO S_MLT (PROCESS_ID,  S_MLT_SEQ,  KEY,            ITEM,          REVISION,
                             ALT,         BCR_ALT,    LVL_,           QTY,           ASSEM,
                             MANUAL,      COST,       MAKE,           EFFBEG,        EFFEND,
                             NEXT,        DESC_,      FEATURE_ID,     GRP_ID,        GRP_REV,
                             MASTSCHED,   MODEL_ID,   PHANTOM,        PLANNED,       PROFORMA,
                             PRP,         GEN_ITEM,   ITM_SRCE_ITEM,  ITM_SRCE_REV,  SELECTION,
                             SEL_RULE_NAME)
          VALUES             (P_PROCESS_ID,  LPAD(TO_CHAR(S_TAIL),7,0),  S_KEY_1,       BM.ITEM,      BM.REVISION,
/* 2010/05/06 Fjcl)N.Ito DEL-START */
--                             BM.ALT_COMP,   BM.BCR_ALT,                 S_NEXT_LEVEL,  BM.COMP_QTY,  ' ',
/* 2010/05/06 Fjcl)N.Ito DEL-END */
/* 2010/05/06 Fjcl)N.Ito ADD-START */
                             BM.ALT_COMP,   BM.BCR_ALT,                 S_NEXT_LEVEL,  BM.COMP_QTY * NVL(S_CUR.QTY,1),  ' ',
/* 2010/05/06 Fjcl)N.Ito ADD-END */
                             ' ',           0,                          ' ',           NULL,         NULL,
                             ' ',           V2_DESCRIPTION,             ' ',           ' ',          ' ',
                             V2_MASTSCHED,  ' ',                        V2_PHANTOM,    V2_PLANNED,   ' ',
                             V2_PRP,        ' ',                        ' ',           ' ',          ' ',
                             ' ');
/* 2010/03/01 Fjcl)Shige MOD-END */

          S_TEMP_NEXT := 'Y';


    END LOOP;

    END IF;


IF S_TEMP_NEXT = 'Y' THEN
  UPDATE S_MLT SET NEXT = 'Y' WHERE (PROCESS_ID = P_PROCESS_ID) AND (S_MLT_SEQ = S_CUR.S_MLT_SEQ);
END IF;

EXCEPTION
WHEN NO_DATA_FOUND THEN
     S_CURRENT := S_CURRENT + 1;
END;

<<NEXT>>
NULL;
END LOOP;

IF P_EXCL_GENITEM = 'Y' THEN
   DELETE S_MLT WHERE PROCESS_ID = P_PROCESS_ID AND
    EXISTS(SELECT * FROM ITCCNADD WHERE
        CCN = P_CCN AND
        ITEM = S_MLT.ITEM AND
        REVISION = S_MLT.REVISION AND
        CONV_GENERIC_ITEM = 'Y');
/* 2010/03/01 Fjcl)Shige MOD-START */
--   COMMIT;
/* 2010/03/01 Fjcl)Shige MOD-END */
END IF;

DELETE S_MLBOM WHERE PROCESS_ID = P_PROCESS_ID;
/* 2010/03/01 Fjcl)Shige MOD-START */
--   COMMIT;
/* 2010/03/01 Fjcl)Shige MOD-END */

/* 2010/03/01 Fjcl)Shige ADD-START */
  IF P_DMY_PASS != 'Y' AND P_ML = 'S' THEN

    DELETE FROM S_MLT
    WHERE   PROCESS_ID = P_PROCESS_ID
        AND LVL_ > 1;

  END IF;

  IF P_DMY_PASS = 'Y' AND P_ML = 'M' THEN

    DELETE FROM S_MLT
    WHERE   PROCESS_ID = P_PROCESS_ID
        AND LVL_ > 0
        AND PHANTOM = 'Y';

  END IF;

  IF P_DMY_PASS = 'Y' AND P_ML = 'S' THEN
    INSERT INTO S_MLBOM (PROCESS_ID,     SML_BOM_KEY,    ITEM,       REVISION,  ALT,
                         BCR_ALT,        LVL_,           QTY,        ASSEM,     PARENT_COST_MANUAL,
                         COST,           ITEM_CCN_MAKE,  EFFBEG,     EFFEND,    DESC_,
                         GRP_ID,         GRP_REV,        MASTSCHED,  PHANTOM,   PLANNED,
                         PROFORMA,       FEATURE_ID,     MODEL_ID,   PRP,       GEN_ITEM,
                         ITM_SRCE_ITEM,  ITM_SRCE_REV,   SELECTION,  SEL_RULE_NAME)
    SELECT               PROCESS_ID,     KEY,            ITEM,       REVISION,  ALT,
                         BCR_ALT,        LVL_,           QTY,        ASSEM,     MANUAL,
                         COST,           MAKE,           EFFBEG,     EFFEND,    DESC_,
                         GRP_ID,         GRP_REV,        MASTSCHED,  PHANTOM,   PLANNED,
                         PROFORMA,       FEATURE_ID,     MODEL_ID,   PRP,       GEN_ITEM,
                         ITM_SRCE_ITEM,  ITM_SRCE_REV,   SELECTION,  SEL_RULE_NAME
    FROM     S_MLT
      WHERE    (PROCESS_ID = P_PROCESS_ID)
           AND (LVL_ <= 1)
           AND ((P_END != 'Y')
                OR  (NEXT != 'Y')
                OR  (LVL_ = 0));

    FOR V_LVL_COUNT IN 1..32 LOOP

      FOR MC IN MLBOM_CUR(P_PROCESS_ID, V_LVL_COUNT) LOOP
        IF MC.PHANTOM = 'Y' THEN
          INSERT INTO S_MLBOM (PROCESS_ID,     SML_BOM_KEY,    ITEM,       REVISION,  ALT,
                               BCR_ALT,        LVL_,           QTY,        ASSEM,     PARENT_COST_MANUAL,
                               COST,           ITEM_CCN_MAKE,  EFFBEG,     EFFEND,    DESC_,
                               GRP_ID,         GRP_REV,        MASTSCHED,  PHANTOM,   PLANNED,
                               PROFORMA,       FEATURE_ID,     MODEL_ID,   PRP,       GEN_ITEM,
                               ITM_SRCE_ITEM,  ITM_SRCE_REV,   SELECTION,  SEL_RULE_NAME)
          SELECT               PROCESS_ID,     KEY,            ITEM,       REVISION,  ALT,
                               BCR_ALT,        LVL_,           QTY,        ASSEM,     MANUAL,
                               COST,           MAKE,           EFFBEG,     EFFEND,    DESC_,
                               GRP_ID,         GRP_REV,        MASTSCHED,  PHANTOM,   PLANNED,
                               PROFORMA,       FEATURE_ID,     MODEL_ID,   PRP,       GEN_ITEM,
                               ITM_SRCE_ITEM,  ITM_SRCE_REV,   SELECTION,  SEL_RULE_NAME
          FROM     S_MLT
          WHERE    (PROCESS_ID = P_PROCESS_ID)
               AND (SUBSTR(KEY,1,4 * V_LVL_COUNT) = MC.SML_BOM_KEY)
               AND (LVL_ = V_LVL_COUNT + 1)
               AND ((P_END != 'Y')
                     OR  (NEXT != 'Y')
                     OR  (LVL_ = 0));
        END IF;
      END LOOP;
    END LOOP;

    DELETE FROM S_MLBOM
    WHERE   PROCESS_ID = P_PROCESS_ID
        AND LVL_ > 0
        AND PHANTOM = 'Y';

  ELSE
/* 2010/03/01 Fjcl)Shige ADD-END */

INSERT INTO S_MLBOM (PROCESS_ID,SML_BOM_KEY,ITEM,REVISION,ALT,BCR_ALT,LVL_,QTY,ASSEM,PARENT_COST_MANUAL,COST,ITEM_CCN_MAKE,
         EFFBEG,EFFEND,DESC_,GRP_ID,GRP_REV,MASTSCHED,PHANTOM,PLANNED,PROFORMA,FEATURE_ID,MODEL_ID,PRP,
         GEN_ITEM,ITM_SRCE_ITEM,ITM_SRCE_REV,SELECTION,SEL_RULE_NAME)
SELECT PROCESS_ID,KEY,ITEM,REVISION,ALT,BCR_ALT,LVL_,QTY,ASSEM,MANUAL,COST,MAKE,EFFBEG,EFFEND,DESC_,GRP_ID,GRP_REV,MASTSCHED,
       PHANTOM,PLANNED,PROFORMA,FEATURE_ID,MODEL_ID,PRP,GEN_ITEM,ITM_SRCE_ITEM,ITM_SRCE_REV,SELECTION,SEL_RULE_NAME
FROM S_MLT
WHERE (PROCESS_ID = P_PROCESS_ID) AND
      (
        (P_END != 'Y') OR
        (NEXT != 'Y')  OR
        (LVL_ = 0)
      )
;

/* 2010/03/01 Fjcl)Shige ADD-START */
  END IF;
/* 2010/03/01 Fjcl)Shige ADD-END */

/* 2010/03/01 Fjcl)Shige DEL-START */
--COMMIT;
/* 2010/03/01 Fjcl)Shige DEL-END */

DELETE S_MLT WHERE PROCESS_ID = P_PROCESS_ID;

/* 2010/03/01 Fjcl)Shige DEL-START */
--COMMIT;
/* 2010/03/01 Fjcl)Shige DEL-END */

END U_MLWU;

PROCEDURE HIER_EXP(P_H_PROCESS_ID                   S_MLT.PROCESS_ID%TYPE,
       P_H_CCN                          CCN.CCN%TYPE,
       P_H_ITEM                         BOM.ITEM%TYPE,
       P_H_REV                          BOM.REVISION%TYPE,
       P_H_EXCL_PROFORMA                VARCHAR2,
       P_H_TAIL IN                      NUMBER,
       P_H_CURRENT                      NUMBER,
       P_HO_TAIL OUT                    NUMBER,
       P_HO_CURRENT OUT                 NUMBER,
       P_COMP_SEQ OUT                   NUMBER) IS

V_CON_GRP_ID       PRO_HIER.CON_GRP_ID%TYPE;
V_CON_GRP_REV      PRO_HIER.CON_GRP_ID%TYPE;
V_MODEL_ID         PRO_HIER.MODEL_ID%TYPE;
V_FEATURE_ID       PRO_HIER.FEATURE_ID%TYPE;
V_COMP_MODEL_ID    PRO_HIER.COMP_MODEL_ID%TYPE;
V_COMP_FEATURE_ID  PRO_HIER.COMP_FEATURE_ID%TYPE;
V_OPTION_ID        PRO_HIER.OPTION_ID%TYPE;
V_OPTION_REV       PRO_HIER.OPTION_REV%TYPE;
V_S_GRP_ID         PRO_HIER.CON_GRP_ID%TYPE;
V_S_GRP_REV        PRO_HIER.CON_GRP_REV%TYPE;
V_S_FEATURE_ID     PRO_HIER.FEATURE_ID%TYPE;
V_S_MODEL_ID       PRO_HIER.MODEL_ID%TYPE;
V_PROFORMA         VARCHAR2(1);
V_DESC             item.description%type;
V_CURRENT          NUMBER;
V_TAIL             NUMBER;
V_NEXT_LEVEL       NUMBER;
V_COMP_SEQ         NUMBER;
V_KEY              S_MLBOM.SML_BOM_KEY%TYPE;
V_START            NUMBER;
V_END              NUMBER;
V_PART1            S_MLBOM.SML_BOM_KEY%TYPE;
V_PART2            S_MLBOM.SML_BOM_KEY%TYPE;
V_PART3            S_MLBOM.SML_BOM_KEY%TYPE;
V_CUR              S_MLT%ROWTYPE;
V_TEMP_NEXT        S_MLT.NEXT%TYPE;
V_PASS             NUMBER;
V_PROFORMA_FOUND   VARCHAR2(1);
V_GEN_ITEM         CON_FEAT.GEN_ITEM%TYPE;
V_SOURCE_ITEM      CON_FEAT.GEN_ITM_SRCE_ITEM%TYPE;
V_SOURCE_REV       CON_FEAT.GEN_ITM_SRCE_REV%TYPE;
V_SELECTION        PRO_HIER.SELECTION%TYPE;
V_SEL_RULE_NAME    PRO_HIER.SEL_RULE_NAME%TYPE;


CURSOR HIER_CUR(H_CCN CCN.CCN%TYPE,H_CON_GRP_ID PRO_HIER.CON_GRP_ID%TYPE,
         H_CON_GRP_REV PRO_HIER.CON_GRP_REV%TYPE,H_MODEL_ID PRO_HIER.MODEL_ID%TYPE,
         H_COMP_FEATURE_ID PRO_HIER.COMP_FEATURE_ID%TYPE,H_COMP_MODEL_ID PRO_HIER.COMP_MODEL_ID%TYPE,
         H_OPTION_ID PRO_HIER.OPTION_ID%TYPE,H_OPTION_REV PRO_HIER.OPTION_REV%TYPE)
IS
SELECT A.CON_GRP_ID,A.CON_GRP_REV,A.MODEL_ID,A.FEATURE_ID,A.PLANNING_QTY
FROM PRO_HIER A
WHERE
(A.CCN = H_CCN) AND
(A.CON_GRP_ID = H_CON_GRP_ID OR A.TYPE_ = 'O') AND
(A.CON_GRP_REV = H_CON_GRP_REV OR A.TYPE_ = 'O') AND
(A.MODEL_ID = H_MODEL_ID OR A.TYPE_ = 'O' OR A.TYPE_ = 'M') AND
(A.COMP_FEATURE_ID = H_COMP_FEATURE_ID) AND
(A.COMP_MODEL_ID = H_COMP_MODEL_ID) AND
(A.OPTION_ID = H_OPTION_ID) AND
(A.OPTION_REV = H_OPTION_REV)
ORDER BY A.PRO_HIER_USEQ;

BEGIN

V_CURRENT := P_H_CURRENT - 1;
V_TAIL := P_H_TAIL;
P_HO_TAIL := V_TAIL;
P_COMP_SEQ := 0;
V_PASS := 0;
V_PROFORMA_FOUND := ' ';

WHILE V_TAIL > V_CURRENT LOOP
    V_CURRENT := V_CURRENT + 1;
    P_HO_CURRENT := V_CURRENT;
    V_PASS := V_PASS + 1;
    SELECT * INTO V_CUR FROM S_MLT WHERE (PROCESS_ID = P_H_PROCESS_ID) AND
    (S_MLT_SEQ = LPAD(TO_CHAR(V_CURRENT),7,0));
    IF V_CUR.LVL_ > 32 THEN EXIT; END IF;
    V_NEXT_LEVEL := V_CUR.LVL_ + 1;
    V_COMP_SEQ := 0;
    V_KEY := V_CUR.KEY;
    V_START := V_CUR.LVL_ * 4 + 1;
    V_END := V_START + 3;
    V_TEMP_NEXT := ' ';
    IF V_PASS = 1 OR V_CUR.PROFORMA = 'F' OR
                V_CUR.PROFORMA = 'M' THEN
       IF V_PASS = 1 THEN
          V_CON_GRP_ID := ' ';
          V_CON_GRP_REV := ' ';
          V_MODEL_ID := ' ';
          V_COMP_MODEL_ID := ' ';
          V_COMP_FEATURE_ID := ' ';
          V_OPTION_ID := P_H_ITEM;
          V_OPTION_REV := P_H_REV;
       ELSIF V_CUR.PROFORMA = 'F' THEN
          V_CON_GRP_ID := V_CUR.GRP_ID;
          V_CON_GRP_REV := V_CUR.GRP_REV;
          V_MODEL_ID := V_CUR.MODEL_ID;
          V_COMP_FEATURE_ID := V_CUR.FEATURE_ID;
          V_COMP_MODEL_ID := ' ';
          V_OPTION_ID := ' ';
          V_OPTION_REV := ' ';
       ELSIF V_CUR.PROFORMA = 'M' THEN
          V_CON_GRP_ID := V_CUR.GRP_ID;
          V_CON_GRP_REV := V_CUR.GRP_REV;
          V_MODEL_ID := ' ';
          V_COMP_FEATURE_ID := ' ';
          V_COMP_MODEL_ID := V_CUR.MODEL_ID;
          V_OPTION_ID := ' ';
          V_OPTION_REV := ' ';
       END IF;

     FOR PH IN HIER_CUR(P_H_CCN,V_CON_GRP_ID,V_CON_GRP_REV,V_MODEL_ID,V_COMP_FEATURE_ID,
            V_COMP_MODEL_ID,V_OPTION_ID,V_OPTION_REV) LOOP
            V_COMP_SEQ := V_COMP_SEQ + 1;
            IF V_PASS = 1 THEN
            P_COMP_SEQ := V_COMP_SEQ;
            END IF;
            V_TAIL := V_TAIL + 1;
            P_HO_TAIL := V_TAIL;
            V_PROFORMA_FOUND := 'Y';
            IF V_START = 1 THEN
               V_PART1 := NULL;
            ELSE
               V_PART1 := SUBSTR(V_KEY,1,V_START - 1);
            END IF;
            V_PART2 := LPAD(V_COMP_SEQ,4,'0');
            V_PART3 := SUBSTR(V_KEY,V_END + 1);
            V_KEY := V_PART1 || V_PART2 || V_PART3;
            -- dbms_output.put_line('v_key = ' || v_key);
     IF (PH.FEATURE_ID IS NULL OR PH.FEATURE_ID = ' ') AND
        (PH.MODEL_ID IS NULL OR PH.MODEL_ID = ' ') THEN
        V_S_GRP_ID := PH.CON_GRP_ID;
        V_S_GRP_REV := PH.CON_GRP_REV;
        V_S_FEATURE_ID := ' ';
        V_S_MODEL_ID := ' ';
        V_PROFORMA := 'G';
        V_SOURCE_ITEM := ' ';
        V_SOURCE_REV := ' ';
        V_SELECTION := ' ';
        V_SEL_RULE_NAME := ' ';
        SELECT SUBSTR(DESC_,1,50),GEN_ITEM INTO V_DESC,V_GEN_ITEM FROM CON_GRP WHERE CCN = P_H_CCN AND
            CON_GRP_ID = PH.CON_GRP_ID AND CON_GRP_REV = PH.CON_GRP_REV;

     ELSE
        IF PH.FEATURE_ID <> ' ' THEN
           V_S_FEATURE_ID := PH.FEATURE_ID;
           V_S_GRP_ID := PH.CON_GRP_ID;
           V_S_GRP_REV := PH.CON_GRP_REV;
           V_S_MODEL_ID := PH.MODEL_ID;
           V_PROFORMA := 'F';
           SELECT SELECTION,SEL_RULE_NAME INTO V_SELECTION,V_SEL_RULE_NAME
           FROM PRO_HIER
           WHERE CCN = P_H_CCN AND
           CON_GRP_ID = PH.CON_GRP_ID AND
           CON_GRP_REV = PH.CON_GRP_REV AND
           MODEL_ID = PH.MODEL_ID AND
           COMP_FEATURE_ID = PH.FEATURE_ID;

           SELECT SUBSTR(DESC_,1,50),GEN_ITEM,GEN_ITM_SRCE_ITEM,GEN_ITM_SRCE_REV
           INTO V_DESC,V_GEN_ITEM,V_SOURCE_ITEM,V_SOURCE_REV
           FROM CON_FEAT WHERE CCN = P_H_CCN AND
          CON_GRP_ID = PH.CON_GRP_ID AND CON_GRP_REV = PH.CON_GRP_REV AND
          MODEL_ID = PH.MODEL_ID AND FEATURE_ID = PH.FEATURE_ID;

        ELSE
           V_S_MODEL_ID := PH.MODEL_ID;
           V_S_GRP_ID := PH.CON_GRP_ID;
           V_S_GRP_REV := PH.CON_GRP_REV;
           V_S_FEATURE_ID := ' ';
           V_PROFORMA := 'M';
           V_GEN_ITEM := ' ';
           V_SOURCE_ITEM := ' ';
           V_SOURCE_REV := ' ';
           V_SELECTION := ' ';
           V_SEL_RULE_NAME := ' ';
           SELECT SUBSTR(DESC_,1,50) INTO V_DESC FROM CON_MOD WHERE CCN = P_H_CCN AND
          CON_GRP_ID = PH.CON_GRP_ID AND CON_GRP_REV = PH.CON_GRP_REV AND
          MODEL_ID = PH.MODEL_ID;

        END IF;
     END IF;

INSERT INTO
S_MLT(PROCESS_ID,S_MLT_SEQ,KEY,ITEM,REVISION,ALT,BCR_ALT,LVL_,QTY,ASSEM,MANUAL,COST,MAKE,EFFBEG,
      EFFEND,NEXT,DESC_,FEATURE_ID,GRP_ID,GRP_REV,MASTSCHED,MODEL_ID,PHANTOM,PLANNED,PROFORMA,PRP,
      GEN_ITEM,ITM_SRCE_ITEM,ITM_SRCE_REV,SELECTION,SEL_RULE_NAME)
VALUES(P_H_PROCESS_ID,LPAD(TO_CHAR(V_TAIL),7,0),V_KEY,' ',' ',' ',' ',V_NEXT_LEVEL,PH.PLANNING_QTY,
       ' ',' ',0,' ',NULL,NULL,' ',V_DESC,V_S_FEATURE_ID,V_S_GRP_ID,V_S_GRP_REV,' ',V_S_MODEL_ID,' ',' ',V_PROFORMA,' ',
       V_GEN_ITEM,V_SOURCE_ITEM,V_SOURCE_REV,V_SELECTION,V_SEL_RULE_NAME);
    V_TEMP_NEXT := 'Y';
    END LOOP;
    END IF;

IF V_PROFORMA_FOUND != 'Y' THEN
   P_HO_TAIL := P_H_TAIL;
   P_HO_CURRENT := P_H_CURRENT;
END IF;

IF V_TEMP_NEXT = 'Y' THEN
  UPDATE S_MLT SET NEXT = 'Y' WHERE (PROCESS_ID = P_H_PROCESS_ID) AND (S_MLT_SEQ = V_CUR.S_MLT_SEQ);
END IF;

END LOOP;

END HIER_EXP;

PROCEDURE GET_MLT_SEQ(P_PROCESS_ID IN S_MLT.PROCESS_ID%TYPE,
          P_LAST_READ_SEQ IN OUT NUMBER) IS

V_PROFORMA            S_MLT.PROFORMA%TYPE;
V_PROFORMA_FOUND      VARCHAR2(1);

BEGIN

V_PROFORMA_FOUND := 'Y';

WHILE V_PROFORMA_FOUND = 'Y' LOOP

      P_LAST_READ_SEQ := P_LAST_READ_SEQ + 1;

      SELECT PROFORMA INTO V_PROFORMA FROM S_MLT WHERE
      PROCESS_ID = P_PROCESS_ID AND
      S_MLT_SEQ = LPAD(TO_CHAR(P_LAST_READ_SEQ),7,0);
      IF V_PROFORMA != ' ' THEN
   V_PROFORMA_FOUND := 'Y';
      ELSE
   V_PROFORMA_FOUND := ' ';
      END IF;

END LOOP;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
       V_PROFORMA_FOUND := ' ';

END GET_MLT_SEQ;

END C_X9106Q;
/
