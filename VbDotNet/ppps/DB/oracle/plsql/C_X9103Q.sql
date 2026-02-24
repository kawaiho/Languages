CREATE OR REPLACE PACKAGE GLOVIA.C_X9103Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 部品表正展開
  概要   : 指定品番について、部品表正展開を行う。
           Glovia標準の多段階正展開モジュールに以下の機能を
           追加する。
            ①ダミー品目の透過指定（DMY_PASS='Y'：透過する）
            ②展開レベルの指定（ML='S'：１段階、'M'：多段階）
            ③ソート指定
              [引数]SORT='S'：BOM_USEQ順
              [引数]SORT='C'：COMP_ITEM,COMP_REV順
              [引数]SORT='B'：BALLOON順
  名前   : C_X9103Q
  履歴   :
    2010-03-01  Fjcl)Shige   流用新規作成（流用元：U_MLBOM）
    2014-04-23  FW)ISHIGURO  修正  v2.001
      － S_MLT.SELECTIONおよびS_MLBOM.SELECTIONに選択品フラグ値を設定する。
         また、品目（親）がダミーで選択品フラグ値が'Y'の場合には、構成品（子）
         の選択品フラグ値にも'Y'を設定する。
    2014-05-20  FW)ISHIGURO  修正  v2.002
      1) 選択品フラグの値を、空白（選択品でない）か、'0', '1', '2',..., '9',
         'A', 'B',..., 'Y', 'Z', 'a', 'b',..., 'y', 'z'（選択品）とする。
         'z'に達したら'0'に戻す。
      2) 選択品フラグの値の設定をオプションパラメタの指定によるように修正する。
      3) [S_MLT]追加プロシジャの選択品フラグパラメタをオプションパラメタに修正
         する。
*******************************************************************************/

PROCEDURE MAIN(P_PROCESS_ID            S_MLBOM.PROCESS_ID%TYPE,
               P_CCN                   CCN.CCN%TYPE,
               P_ITEM                  BOM.ITEM%TYPE,
               P_REVISION              BOM.REVISION%TYPE,
               P_BCR_TYPE              BOM.BCR_TYPE%TYPE,
               P_BCR_ALT               BOM.BCR_ALT%TYPE,
               P_ASSEM_QTY             VARCHAR2,
               P_INCL_COST             VARCHAR2,
               P_INCL_ALT              VARCHAR2,
               P_EFFDATE               DATE,
               P_SUMMARY               VARCHAR2,
               P_SORT                  VARCHAR2,
/* 2010/03/01 Fjcl)Shige MOD-START */
--               P_SERIAL_TRACE VARCHAR2 DEFAULT 'N');
               P_SERIAL_TRACE VARCHAR2 DEFAULT 'N',
               P_DMY_PASS              VARCHAR2,
               -- 2014-05-19 fw)ishiguro mod-start v1.008
--             P_ML                    VARCHAR2);
               P_ML                    VARCHAR2,
               P_ALT_COMP_MARK         VARCHAR2 DEFAULT ' ');
               -- 2014-05-19 fw)ishiguro mod-end
/* 2010/03/01 Fjcl)Shige MOD-END */

/* 2010/03/01 Fjcl)Shige MOD-START */
--PROCEDURE BOM_PROC(BM_COMP_ITEM BOM.COMP_ITEM%TYPE,BM_COMP_REV BOM.COMP_REV%TYPE,
--                   BM_ALT_COMP BOM.ALT_COMP%TYPE,BM_COMP_QTY BOM.COMP_QTY%TYPE,
--                   BM_EFFBEG BOM.EFFBEG%TYPE,BM_EFFEND BOM.EFFEND%TYPE,BM_BALLOON BOM.BALLOON%TYPE);
-- 2014-04-24 fw)ishiguro mod-start v2.001
--PROCEDURE BOM_PROC(BM_COMP_ITEM BOM.COMP_ITEM%TYPE,BM_COMP_REV BOM.COMP_REV%TYPE,
--                   BM_ALT_COMP BOM.ALT_COMP%TYPE,BM_COMP_QTY BOM.COMP_QTY%TYPE,
--                   BM_EFFBEG BOM.EFFBEG%TYPE,BM_EFFEND BOM.EFFEND%TYPE,BM_BALLOON BOM.BALLOON%TYPE,
--                   BM_MAKE ITEM_CCN.MAKE%TYPE,BM_PHANTOM ITEM_CCN.PHANTOM%TYPE,
--                   BM_PLANNED ITEM_CCN.PLANNED%TYPE,BM_MASTSCHED ITEM_CCN.MASTSCHED%TYPE);
/* 2010/03/01 Fjcl)Shige MOD-END */
  PROCEDURE BOM_PROC(
    BM_COMP_ITEM    BOM.COMP_ITEM%TYPE,
    BM_COMP_REV     BOM.COMP_REV%TYPE,
    BM_ALT_COMP     BOM.ALT_COMP%TYPE,
    BM_COMP_QTY     BOM.COMP_QTY%TYPE,
    BM_EFFBEG       BOM.EFFBEG%TYPE,
    BM_EFFEND       BOM.EFFEND%TYPE,
    BM_BALLOON      BOM.BALLOON%TYPE,
    BM_MAKE         ITEM_CCN.MAKE%TYPE,
    BM_PHANTOM      ITEM_CCN.PHANTOM%TYPE,
    BM_PLANNED      ITEM_CCN.PLANNED%TYPE,
    BM_MASTSCHED    ITEM_CCN.MASTSCHED%TYPE,
    -- 2014-05-20 fw)ishiguro mod-start v2.002
--  BM_ALT_COMP_FLG VARCHAR2);
    BM_ALT_COMP_FLG VARCHAR2 DEFAULT ' ');
    -- 2014-05-20 fw)ishiguro mod-end
-- 2014-04-24 fw)ishiguro mod-end

END C_X9103Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_X9103Q  AS

S_CURRENT                NUMBER;
S_TAIL                   NUMBER;
S_NEXT_LEVEL             NUMBER;
S_PARENT_MANUAL          CHAR;
S_COMP_SEQ               NUMBER;
S_KEY_1                  S_MLBOM.SML_BOM_KEY%TYPE;
S_SAVE_KEY               S_MLBOM.SML_BOM_KEY%TYPE;
S_START                  NUMBER;
S_END                    NUMBER;
TEMP_COST                COST_ITM.ITEM_COST21%TYPE;
TEMP_VA_COST             CST_IDET.VA_COST_AMT21%TYPE;
TEMP_MAKE                ITEM_CCN.MAKE%TYPE;
TEMP_MANUAL              COST_ITM.COST_MANUAL%TYPE;
PART1                    S_MLBOM.SML_BOM_KEY%TYPE;
PART2                    S_MLBOM.SML_BOM_KEY%TYPE;
PART3                    S_MLBOM.SML_BOM_KEY%TYPE;
S_EFFDATE                DATE;
S_ASSEM_QTY              NUMBER;
S_CUR                    S_MLT%ROWTYPE;
MY_PROCESS_ID            S_MLT.PROCESS_ID%TYPE;

/* 2010/03/01 Fjcl)Shige ADD-START */
S_ITEMCCN                ITEM_CCN%ROWTYPE;
V_LVL_COUNT              NUMBER;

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

/*************************************************/
/* メイン処理                                    */
/*************************************************/
PROCEDURE MAIN(P_PROCESS_ID     S_MLBOM.PROCESS_ID%TYPE,
               P_CCN                      CCN.CCN%TYPE,
               P_ITEM                     BOM.ITEM%TYPE,
               P_REVISION              BOM.REVISION%TYPE,
               P_BCR_TYPE              BOM.BCR_TYPE%TYPE,
               P_BCR_ALT               BOM.BCR_ALT%TYPE,
               P_ASSEM_QTY             VARCHAR2,
               P_INCL_COST             VARCHAR2,
               P_INCL_ALT              VARCHAR2,
               P_EFFDATE               DATE,
               P_SUMMARY               VARCHAR2,
               P_SORT                  VARCHAR2,
/* 2010/03/01 Fjcl)Shige MOD-START */
--               P_SERIAL_TRACE VARCHAR2 DEFAULT 'N') IS
               P_SERIAL_TRACE VARCHAR2 DEFAULT 'N',
               P_DMY_PASS              VARCHAR2,
               -- 2014-05-19 fw)ishiguro mod-start v1.008
--             P_ML                    VARCHAR2) IS
               P_ML                    VARCHAR2,
               P_ALT_COMP_MARK         VARCHAR2 DEFAULT ' ') IS
               -- 2014-05-19 fw)ishiguro mod-end
/* 2010/03/01 Fjcl)Shige MOD-END */

/* 2010/03/01 Fjcl)Shige MOD-START */
--CURSOR BOM_CUR(B_CCN CCN.CCN%TYPE,B_BCR_TYPE BOM.BCR_TYPE%TYPE,B_ITEM BOM.ITEM%TYPE,
--               B_REVISION BOM.REVISION%TYPE,B_BCR_ALT BOM.BCR_ALT%TYPE,B_EFFDATE DATE,B_INCL_ALT VARCHAR2)
--IS
--SELECT COMP_ITEM,COMP_REV,ALT_COMP,COMP_QTY,EFFBEG,EFFEND,BALLOON FROM BOM
--WHERE
--(CCN = B_CCN) AND
--(BCR_TYPE = B_BCR_TYPE) AND
--(ITEM = B_ITEM) AND
--(REVISION = B_REVISION) AND
--(BCR_ALT = B_BCR_ALT) AND
--(B_EFFDATE IS NULL OR ((EFFBEG IS NULL OR EFFBEG <= B_EFFDATE) AND (EFFEND IS NULL OR EFFEND >= B_EFFDATE))) AND
--(B_INCL_ALT = 'Y' OR ALT_COMP = ' ')
---- PRD1102-02/16/05-check for serial trace
--AND (SERIAL_TRACE = DECODE(P_SERIAL_TRACE,'N',SERIAL_TRACE,P_SERIAL_TRACE))
--ORDER BY BOM_USEQ;
-- 2014-04-24 fw)ishiguro mod-start v2.001
--CURSOR BOM_CUR(B_CCN CCN.CCN%TYPE,B_BCR_TYPE BOM.BCR_TYPE%TYPE,B_ITEM BOM.ITEM%TYPE,
--               B_REVISION BOM.REVISION%TYPE,B_BCR_ALT BOM.BCR_ALT%TYPE,B_EFFDATE DATE,B_INCL_ALT VARCHAR2)
--IS
--SELECT B.COMP_ITEM,B.COMP_REV,B.ALT_COMP,B.COMP_QTY,B.EFFBEG,B.EFFEND,B.BALLOON,
--       A.MAKE, A.PHANTOM, A.PLANNED, A.MASTSCHED
--  FROM BOM B, ITEM_CCN A
--WHERE
--(B.CCN = B_CCN) AND
--(B.BCR_TYPE = B_BCR_TYPE) AND
--(B.ITEM = B_ITEM) AND
--(B.REVISION = B_REVISION) AND
--(B.BCR_ALT = B_BCR_ALT) AND
--(B_EFFDATE IS NULL OR ((B.EFFBEG IS NULL OR B.EFFBEG <= B_EFFDATE) AND (B.EFFEND IS NULL OR B.EFFEND >= B_EFFDATE))) AND
--(B_INCL_ALT = 'Y' OR B.ALT_COMP = ' ')
---- PRD1102-02/16/05-check for serial trace
--AND (B.SERIAL_TRACE = DECODE(P_SERIAL_TRACE,'N',B.SERIAL_TRACE,P_SERIAL_TRACE))
--  AND B.CCN = A.CCN
--  AND B.COMP_ITEM = A.ITEM
--  AND B.COMP_REV = A.REVISION
--ORDER BY B.BOM_USEQ;
--/* 2010/03/01 Fjcl)Shige MOD-END */
  CURSOR BOM_CUR(
    B_CCN       CCN.CCN%TYPE,
    B_BCR_TYPE  BOM.BCR_TYPE%TYPE,
    B_ITEM      BOM.ITEM%TYPE,
    B_REVISION  BOM.REVISION%TYPE,
    B_BCR_ALT   BOM.BCR_ALT%TYPE,
    B_EFFDATE   DATE,
    B_INCL_ALT  VARCHAR2)
  IS
    SELECT B.COMP_ITEM,
           B.COMP_REV,
           B.ALT_COMP,
           B.COMP_QTY,
           B.EFFBEG,
           B.EFFEND,
           B.BALLOON,
           A.MAKE,
           A.PHANTOM,
           A.PLANNED,
           A.MASTSCHED,
           SUBSTR(A.USER2, 1, 1) AS ALT_COMP_FLG
      FROM BOM B,
           ITEM_CCN A
     WHERE (B.CCN = B_CCN)
       AND (B.BCR_TYPE = B_BCR_TYPE)
       AND (B.ITEM = B_ITEM)
       AND (B.REVISION = B_REVISION)
       AND (B.BCR_ALT = B_BCR_ALT)
       AND (B_EFFDATE IS NULL
         OR   ((B.EFFBEG IS NULL OR B.EFFBEG <= B_EFFDATE)
           AND (B.EFFEND IS NULL OR B.EFFEND >= B_EFFDATE)))
       AND (B_INCL_ALT = 'Y' OR B.ALT_COMP = ' ')
-- PRD1102-02/16/05-check for serial trace
       AND (B.SERIAL_TRACE = DECODE(P_SERIAL_TRACE, 'N', B.SERIAL_TRACE, P_SERIAL_TRACE))
       AND B.CCN = A.CCN
       AND B.COMP_ITEM = A.ITEM
       AND B.COMP_REV = A.REVISION
     ORDER BY B.BOM_USEQ;
-- 2014-04-23 fw)ishiguro mod-end

/* 2010/03/01 Fjcl)Shige MOD-START */
--CURSOR BOM_CUR2(B_CCN CCN.CCN%TYPE,B_BCR_TYPE BOM.BCR_TYPE%TYPE,B_ITEM BOM.ITEM%TYPE,
--                B_REVISION BOM.REVISION%TYPE,B_BCR_ALT BOM.BCR_ALT%TYPE,B_EFFDATE DATE,B_INCL_ALT VARCHAR2)
--IS
--SELECT COMP_ITEM,COMP_REV,ALT_COMP,COMP_QTY,EFFBEG,EFFEND,BALLOON FROM BOM
--WHERE
--(CCN = B_CCN) AND
--(BCR_TYPE = B_BCR_TYPE) AND
--(ITEM = B_ITEM) AND
--(REVISION = B_REVISION) AND
--(BCR_ALT = B_BCR_ALT) AND
--(B_EFFDATE IS NULL OR ((EFFBEG IS NULL OR EFFBEG <= B_EFFDATE) AND (EFFEND IS NULL OR EFFEND >= B_EFFDATE))) AND
--(B_INCL_ALT = 'Y' OR ALT_COMP = ' ')
---- PRD1102-02/16/05-check for serial trace
--AND (SERIAL_TRACE = DECODE(P_SERIAL_TRACE,'N',SERIAL_TRACE,P_SERIAL_TRACE))
--ORDER BY COMP_ITEM,COMP_REV;
-- 2014-04-24 fw)ishiguro mod-start v2.001
--CURSOR BOM_CUR2(B_CCN CCN.CCN%TYPE,B_BCR_TYPE BOM.BCR_TYPE%TYPE,B_ITEM BOM.ITEM%TYPE,
--                B_REVISION BOM.REVISION%TYPE,B_BCR_ALT BOM.BCR_ALT%TYPE,B_EFFDATE DATE,B_INCL_ALT VARCHAR2)
--IS
--SELECT B.COMP_ITEM,B.COMP_REV,B.ALT_COMP,B.COMP_QTY,B.EFFBEG,B.EFFEND,B.BALLOON,
--       A.MAKE, A.PHANTOM, A.PLANNED, A.MASTSCHED
--  FROM BOM B, ITEM_CCN A
--WHERE
--(B.CCN = B_CCN) AND
--(B.BCR_TYPE = B_BCR_TYPE) AND
--(B.ITEM = B_ITEM) AND
--(B.REVISION = B_REVISION) AND
--(B.BCR_ALT = B_BCR_ALT) AND
--(B_EFFDATE IS NULL OR ((B.EFFBEG IS NULL OR B.EFFBEG <= B_EFFDATE) AND (B.EFFEND IS NULL OR B.EFFEND >= B_EFFDATE))) AND
--(B_INCL_ALT = 'Y' OR B.ALT_COMP = ' ')
---- PRD1102-02/16/05-check for serial trace
--AND (B.SERIAL_TRACE = DECODE(P_SERIAL_TRACE,'N',B.SERIAL_TRACE,P_SERIAL_TRACE))
--  AND B.CCN = A.CCN
--  AND B.COMP_ITEM = A.ITEM
--  AND B.COMP_REV = A.REVISION
--ORDER BY B.COMP_ITEM,B.COMP_REV;
--/* 2010/03/01 Fjcl)Shige MOD-END */
  CURSOR BOM_CUR2(
    B_CCN       CCN.CCN%TYPE,
    B_BCR_TYPE  BOM.BCR_TYPE%TYPE,
    B_ITEM      BOM.ITEM%TYPE,
    B_REVISION  BOM.REVISION%TYPE,
    B_BCR_ALT   BOM.BCR_ALT%TYPE,
    B_EFFDATE   DATE,
    B_INCL_ALT  VARCHAR2)
  IS
    SELECT B.COMP_ITEM,
           B.COMP_REV,
           B.ALT_COMP,
           B.COMP_QTY,
           B.EFFBEG,
           B.EFFEND,
           B.BALLOON,
           A.MAKE,
           A.PHANTOM,
           A.PLANNED,
           A.MASTSCHED,
           SUBSTR(A.USER2, 1, 1) AS ALT_COMP_FLG
      FROM BOM B,
           ITEM_CCN A
     WHERE (B.CCN = B_CCN)
       AND (B.BCR_TYPE = B_BCR_TYPE)
       AND (B.ITEM = B_ITEM)
       AND (B.REVISION = B_REVISION)
       AND (B.BCR_ALT = B_BCR_ALT)
       AND (B_EFFDATE IS NULL
         OR   ((B.EFFBEG IS NULL OR B.EFFBEG <= B_EFFDATE)
           AND (B.EFFEND IS NULL OR B.EFFEND >= B_EFFDATE)))
       AND (B_INCL_ALT = 'Y' OR B.ALT_COMP = ' ')
-- PRD1102-02/16/05-check for serial trace
       AND (B.SERIAL_TRACE = DECODE(P_SERIAL_TRACE, 'N', B.SERIAL_TRACE, P_SERIAL_TRACE))
       AND B.CCN = A.CCN
       AND B.COMP_ITEM = A.ITEM
       AND B.COMP_REV = A.REVISION
     ORDER BY B.COMP_ITEM,
              B.COMP_REV;
-- 2014-04-23 fw)ishiguro mod-end

/* 2010/03/01 Fjcl)Shige MOD-START */
--CURSOR BOM_CUR3(B_CCN CCN.CCN%TYPE,B_BCR_TYPE BOM.BCR_TYPE%TYPE,B_ITEM BOM.ITEM%TYPE,
--                B_REVISION BOM.REVISION%TYPE,B_BCR_ALT BOM.BCR_ALT%TYPE,B_EFFDATE DATE,B_INCL_ALT VARCHAR2)
--IS
--SELECT COMP_ITEM,COMP_REV,ALT_COMP,COMP_QTY,EFFBEG,EFFEND,BALLOON FROM BOM
--WHERE
--(CCN = B_CCN) AND
--(BCR_TYPE = B_BCR_TYPE) AND
--(ITEM = B_ITEM) AND
--(REVISION = B_REVISION) AND
--(BCR_ALT = B_BCR_ALT) AND
--(B_EFFDATE IS NULL OR ((EFFBEG IS NULL OR EFFBEG <= B_EFFDATE) AND (EFFEND IS NULL OR EFFEND >= B_EFFDATE))) AND
--(B_INCL_ALT = 'Y' OR ALT_COMP = ' ')
---- PRD1102-02/16/05-check for serial trace
--AND (SERIAL_TRACE = DECODE(P_SERIAL_TRACE,'N',SERIAL_TRACE,P_SERIAL_TRACE))
--ORDER BY BALLOON;
-- 2014-04-24 fw)ishiguro mod-start v2.001
--CURSOR BOM_CUR3(B_CCN CCN.CCN%TYPE,B_BCR_TYPE BOM.BCR_TYPE%TYPE,B_ITEM BOM.ITEM%TYPE,
--                B_REVISION BOM.REVISION%TYPE,B_BCR_ALT BOM.BCR_ALT%TYPE,B_EFFDATE DATE,B_INCL_ALT VARCHAR2)
--IS
--SELECT B.COMP_ITEM,B.COMP_REV,B.ALT_COMP,B.COMP_QTY,B.EFFBEG,B.EFFEND,B.BALLOON,
--       A.MAKE, A.PHANTOM, A.PLANNED, A.MASTSCHED
--  FROM BOM B, ITEM_CCN A
--WHERE
--(B.CCN = B_CCN) AND
--(B.BCR_TYPE = B_BCR_TYPE) AND
--(B.ITEM = B_ITEM) AND
--(B.REVISION = B_REVISION) AND
--(B.BCR_ALT = B_BCR_ALT) AND
--(B_EFFDATE IS NULL OR ((B.EFFBEG IS NULL OR B.EFFBEG <= B_EFFDATE) AND (B.EFFEND IS NULL OR B.EFFEND >= B_EFFDATE))) AND
--(B_INCL_ALT = 'Y' OR B.ALT_COMP = ' ')
---- PRD1102-02/16/05-check for serial trace
--AND (B.SERIAL_TRACE = DECODE(P_SERIAL_TRACE,'N',B.SERIAL_TRACE,P_SERIAL_TRACE))
--  AND B.CCN = A.CCN
--  AND B.COMP_ITEM = A.ITEM
--  AND B.COMP_REV = A.REVISION
--ORDER BY B.BALLOON;
--/* 2010/03/01 Fjcl)Shige MOD-END */
  CURSOR BOM_CUR3(
    B_CCN       CCN.CCN%TYPE,
    B_BCR_TYPE  BOM.BCR_TYPE%TYPE,
    B_ITEM      BOM.ITEM%TYPE,
    B_REVISION  BOM.REVISION%TYPE,
    B_BCR_ALT   BOM.BCR_ALT%TYPE,
    B_EFFDATE   DATE,
    B_INCL_ALT  VARCHAR2)
  IS
    SELECT B.COMP_ITEM,
           B.COMP_REV,
           B.ALT_COMP,
           B.COMP_QTY,
           B.EFFBEG,
           B.EFFEND,
           B.BALLOON,
           A.MAKE,
           A.PHANTOM,
           A.PLANNED,
           A.MASTSCHED,
           SUBSTR(A.USER2, 1, 1) AS ALT_COMP_FLG
      FROM BOM B,
           ITEM_CCN A
     WHERE (B.CCN = B_CCN)
       AND (B.BCR_TYPE = B_BCR_TYPE)
       AND (B.ITEM = B_ITEM)
       AND (B.REVISION = B_REVISION)
       AND (B.BCR_ALT = B_BCR_ALT)
       AND (B_EFFDATE IS NULL
         OR   ((B.EFFBEG IS NULL OR B.EFFBEG <= B_EFFDATE)
           AND (B.EFFEND IS NULL OR B.EFFEND >= B_EFFDATE)))
       AND (B_INCL_ALT = 'Y' OR B.ALT_COMP = ' ')
-- PRD1102-02/16/05-check for serial trace
       AND (B.SERIAL_TRACE = DECODE(P_SERIAL_TRACE, 'N', B.SERIAL_TRACE, P_SERIAL_TRACE))
       AND B.CCN = A.CCN
       AND B.COMP_ITEM = A.ITEM
       AND B.COMP_REV = A.REVISION
     ORDER BY B.BALLOON;
-- 2014-04-23 fw)ishiguro mod-end

  -- 2014-04-23 fw)ishiguro mod-start v2.001
  V_ALT_COMP_FLG    VARCHAR2(1);     -- 作業用選択品フラグ
  -- 2014-04-23 fw)ishiguro mod-end
  -- 2014-05-20 fw)ishiguro add-start v2.002
  V_ALT_COMP_IDX    NUMBER(2);                                -- 作業用選択品文字列インデクス
  C_ALT_COMP_CHARS  CONSTANT VARCHAR2(62) := '0123456789' ||
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz'; -- 選択品文字列

  -- 内部プロシジャ：
  --   選択品文字を取得、設定する。
  PROCEDURE PR_GET_ALT_COMP_FLG(
    P_ALT_COMP_FLG  IN OUT VARCHAR2,
    P_ALT_COMP_IDX  IN OUT NUMBER)
  IS
  BEGIN

    P_ALT_COMP_IDX := P_ALT_COMP_IDX + 1;
    IF P_ALT_COMP_IDX > 62 THEN
      P_ALT_COMP_IDX := 1;
    END IF;
    P_ALT_COMP_FLG := SUBSTR(C_ALT_COMP_CHARS, P_ALT_COMP_IDX, 1);

  END PR_GET_ALT_COMP_FLG;
  -- 2014-05-20 fw)ishiguro add-end

BEGIN

/* PROCESS_IDの退避 */
MY_PROCESS_ID := P_PROCESS_ID;

/* S_MLTのクリア */
DELETE S_MLT WHERE PROCESS_ID = MY_PROCESS_ID;

/* S_MLBOMのクリア */
DELETE S_MLBOM WHERE PROCESS_ID = MY_PROCESS_ID;

/* 2010/03/01 Fjcl)Shige DEL-START */
--COMMIT;
/* 2010/03/01 Fjcl)Shige DEL-END */

IF P_EFFDATE = TO_DATE('01011800','MMDDYYYY') THEN
        S_EFFDATE := NULL;
ELSE
        S_EFFDATE := P_EFFDATE;
END IF;

/* [引数]構成数を数値型に変換 */
S_ASSEM_QTY := GLOVIA_TO_NUMBER(P_ASSEM_QTY);

/* 2010/03/01 Fjcl)Shige MOD-START */
--/* [引数]品目を0レベルとしてS_MLTに追加 */
--INSERT INTO S_MLT(PROCESS_ID,S_MLT_SEQ,KEY,ITEM,REVISION,ALT,BCR_ALT,LVL_,QTY,ASSEM,MANUAL,COST,MAKE,EFFBEG,EFFEND,NEXT)
--           VALUES(P_PROCESS_ID,'0000001',' ',P_ITEM,P_REVISION,P_BCR_ALT,' ',0,S_ASSEM_QTY,' ',' ',0,' ',NULL,NULL,' ');

/* [引数]品目の従属情報を取得 */
SELECT * INTO S_ITEMCCN FROM ITEM_CCN WHERE (CCN = P_CCN) AND (ITEM = P_ITEM) AND (REVISION = P_REVISION);

  -- 2014-05-20 fw)ishiguro mod-start v2.002
--/* [引数]品目を0レベルとしてS_MLTに追加 */
--INSERT INTO S_MLT(PROCESS_ID  , S_MLT_SEQ, KEY, ITEM  , REVISION,   ALT      , BCR_ALT ,LVL_, QTY,         ASSEM, MANUAL, COST, MAKE,           EFFBEG, EFFEND, NEXT,
--                  PHANTOM,           PLANNED,           MASTSCHED)
--           VALUES(P_PROCESS_ID, '0000001', ' ', P_ITEM, P_REVISION, P_BCR_ALT, ' '     ,   0, S_ASSEM_QTY, ' ',   ' ',    0,    S_ITEMCCN.MAKE, NULL,   NULL,   ' ',
--                  S_ITEMCCN.PHANTOM, S_ITEMCCN.PLANNED, S_ITEMCCN.MASTSCHED);
--/* 2010/03/01 Fjcl)Shige MOD-END */
  V_ALT_COMP_FLG := ' ';
  IF P_ALT_COMP_MARK = 'Y' THEN
    V_ALT_COMP_IDX := 0;
    IF SUBSTR(S_ITEMCCN.USER2, 1, 1) = 'Y' THEN
      V_ALT_COMP_IDX := 1;
      V_ALT_COMP_FLG := SUBSTR(C_ALT_COMP_CHARS, 1, 1);
    END IF;
  END IF;

  /* [引数]品目を0レベルとしてS_MLTに追加 */
  INSERT
    INTO S_MLT (
         PROCESS_ID,
         S_MLT_SEQ,
         KEY,
         ITEM,
         REVISION,
         ALT,
         BCR_ALT,
         LVL_,
         QTY,
         ASSEM,
         MANUAL,
         COST,
         MAKE,
         EFFBEG,
         EFFEND,
         NEXT,
         PHANTOM,
         PLANNED,
         MASTSCHED,
         SELECTION)
  VALUES (
         P_PROCESS_ID,
         '0000001',
         ' ',
         P_ITEM,
         P_REVISION,
         P_BCR_ALT,
         ' ',
         0,
         S_ASSEM_QTY,
         ' ',
         ' ',
         0,
         S_ITEMCCN.MAKE,
         NULL,
         NULL,
         ' ',
         S_ITEMCCN.PHANTOM,
         S_ITEMCCN.PLANNED,
         S_ITEMCCN.MASTSCHED,
         V_ALT_COMP_FLG);
  -- 2014-05-20 fw)ishiguro mod-end

  /* 変数の初期化 */
  S_CURRENT := 0;
  S_TAIL := 1;

/* 展開したデータを全て処理する迄繰り返し */
WHILE S_TAIL > S_CURRENT LOOP

                /* 現在行の加算 */
                S_CURRENT := S_CURRENT + 1;

                /* 現在行のデータをS_MLTから読み込む */
                SELECT * INTO S_CUR FROM S_MLT WHERE (PROCESS_ID = MY_PROCESS_ID) AND
                (S_MLT_SEQ = LPAD(TO_CHAR(S_CURRENT),7,0));

                /* レベルが32を超えていたら終了 */
                IF S_CUR.LVL_ > 32 THEN EXIT; END IF;

                /*IF S_CUR.ALT != ' ' AND S_CUR.LVL_ != 0 THEN GOTO NEXT; END IF;*/

                /* 次レベルの設定 */
                S_NEXT_LEVEL := S_CUR.LVL_ + 1;

                /* 現在行の手動原価積上フラグの退避 */
                S_PARENT_MANUAL := S_CUR.MANUAL;

                /* 構成品数のクリア */
                S_COMP_SEQ := 0;

                /* 現在行のSORT用キーを退避 */
                S_KEY_1 := S_CUR.KEY;

        /*      S_START := S_CUR.LVL_ * 3 + 1;
                S_END := S_START + 2;  */

                /* SORT用キー組立用項目の設定 */
                /* 開始位置=現在行のレベル×４＋１ */
                S_START := S_CUR.LVL_ * 4 + 1;

                /* 終了位置=開始位置＋３ */
                S_END := S_START + 3;

                /* 変数の初期化 */
                TEMP_COST := 0;
                TEMP_VA_COST := 0;
                TEMP_MAKE := ' ';
                TEMP_MANUAL := ' ';

                /* ○○か手動原価積上の場合は対象外 */
                IF P_INCL_COST != 'Y' OR S_PARENT_MANUAL = 'Y' THEN NULL;
                /* 上記以外の場合、S_MLTの原価を更新 */
                ELSE
                                BEGIN
                                        SELECT ITEM_COST21,COST_MANUAL INTO TEMP_COST,TEMP_MANUAL FROM COST_ITM
                                        WHERE CCN = P_CCN AND BCR_TYPE = P_BCR_TYPE AND
                                              ITEM = S_CUR.ITEM AND REVISION = S_CUR.REVISION AND
                                              BCR_ALT = S_CUR.ALT;
                                        EXCEPTION
                                                WHEN NO_DATA_FOUND THEN NULL;
                                END;
                                BEGIN
                                        SELECT VA_COST_AMT21 INTO TEMP_VA_COST FROM CST_IDET
                                        WHERE  CCN = P_CCN AND BCR_TYPE = P_BCR_TYPE AND
                                               ITEM = S_CUR.ITEM AND REVISION = S_CUR.REVISION AND
                                               BCR_ALT = S_CUR.ALT;
                                        EXCEPTION
                                                WHEN NO_DATA_FOUND THEN NULL;
                                END;
                                BEGIN
                                        SELECT MAKE INTO TEMP_MAKE FROM V_ITMCCN
                                        WHERE CCN = P_CCN AND ITEM = S_CUR.ITEM AND REVISION = S_CUR.REVISION
                                               AND BCR_ALT = S_CUR.ALT;
                                        IF TEMP_MANUAL = 'Y' OR TEMP_MAKE != 'Y' THEN
                                                        S_PARENT_MANUAL := 'Y';
                                                        UPDATE S_MLT SET COST = TEMP_COST * S_CUR.QTY WHERE
                                                                     (PROCESS_ID = MY_PROCESS_ID) AND
                                                                      S_MLT_SEQ = S_CUR.S_MLT_SEQ;
                                        ELSE
                                                        UPDATE S_MLT SET COST = TEMP_VA_COST * S_CUR.QTY
                                                              WHERE (PROCESS_ID = MY_PROCESS_ID) AND
                                                                     S_MLT_SEQ = S_CUR.S_MLT_SEQ;
                                        END IF;
                                  EXCEPTION
                                        WHEN NO_DATA_FOUND THEN NULL;
                                END;
                 END IF;

              /* [引数]SORT='S'：BOM_USEQ順の場合 */
              IF P_SORT = 'S' THEN
                   /* 構成品の一覧を取得する */
                   FOR BM IN BOM_CUR(P_CCN,P_BCR_TYPE,S_CUR.ITEM,S_CUR.REVISION,
                                     S_CUR.ALT,S_EFFDATE,P_INCL_ALT)
                    LOOP
                              /* SORT用キーの退避 */
                              S_SAVE_KEY := S_KEY_1 ;

                              -- 2014-04-24 fw)ishiguro mod-start v2.001
                              V_ALT_COMP_FLG := ' ';
                              -- 2014-05-20 fw)ishiguro mod-start v2.002
--                            IF BM.ALT_COMP_FLG = 'Y'
--                                OR (S_CUR.PHANTOM = 'Y' AND S_CUR.SELECTION = 'Y')
--                            THEN
--                              V_ALT_COMP_FLG := 'Y';
--                            END IF;
                              IF P_ALT_COMP_MARK = 'Y' THEN
                                IF BM.ALT_COMP_FLG = 'Y' THEN
                                  PR_GET_ALT_COMP_FLG(V_ALT_COMP_FLG, V_ALT_COMP_IDX);
                                ELSIF S_CUR.PHANTOM = 'Y' AND S_CUR.SELECTION != ' ' THEN
                                  V_ALT_COMP_FLG := S_CUR.SELECTION;
                                END IF;
                              END IF;
                              -- 2014-05-20 fw)ishiguro mod-end
                              -- 2014-04-24 fw)ishiguro mod-end

                              /* 取得した構成品をS_MLTに追加する */
/* 2010/03/01 Fjcl)Shige MOD-START */
--                              BOM_PROC(BM.COMP_ITEM,BM.COMP_REV,BM.ALT_COMP,BM.COMP_QTY,BM.EFFBEG,BM.EFFEND,BM.BALLOON);
                              -- 2014-04-24 fw)ishiguro mod-start v2.001
--                            BOM_PROC(BM.COMP_ITEM,BM.COMP_REV,BM.ALT_COMP,BM.COMP_QTY,BM.EFFBEG,BM.EFFEND,BM.BALLOON,
--                                     BM.MAKE, BM.PHANTOM, BM.PLANNED, BM.MASTSCHED);
-- 2010/03/01 Fjcl)Shige MOD-END **
                              BOM_PROC(
                                BM.COMP_ITEM,
                                BM.COMP_REV,
                                BM.ALT_COMP,
                                BM.COMP_QTY,
                                BM.EFFBEG,
                                BM.EFFEND,
                                BM.BALLOON,
                                BM.MAKE,
                                BM.PHANTOM,
                                BM.PLANNED,
                                BM.MASTSCHED,
                                V_ALT_COMP_FLG);
                              -- 2014-04-24 fw)ishiguro mod-end

                              /* BOM_PROCでS_KEY_1に構成品のSORT用キーが追加されているので、退避したSORT用キーを復元 */
                              S_KEY_1 := S_SAVE_KEY ;
                    END LOOP;
              END IF;

              /* [引数]SORT='C'：COMP_ITEM,COMP_REV順の場合 */
              IF P_SORT = 'C' THEN
                   /* 構成品の一覧を取得する */
                    FOR BM IN BOM_CUR2(P_CCN,P_BCR_TYPE,S_CUR.ITEM,S_CUR.REVISION,
                                       S_CUR.ALT,S_EFFDATE,P_INCL_ALT)
                        LOOP
                            S_SAVE_KEY := S_KEY_1 ;

                            -- 2014-04-24 fw)ishiguro mod-start v2.001
                            V_ALT_COMP_FLG := ' ';
                            -- 2014-05-20 fw)ishiguro mod-start v2.002
--                          IF BM.ALT_COMP_FLG = 'Y'
--                              OR (S_CUR.PHANTOM = 'Y' AND S_CUR.SELECTION = 'Y')
--                          THEN
--                            V_ALT_COMP_FLG := 'Y';
--                          END IF;
                            IF P_ALT_COMP_MARK = 'Y' THEN
                              IF BM.ALT_COMP_FLG = 'Y' THEN
                                PR_GET_ALT_COMP_FLG(V_ALT_COMP_FLG, V_ALT_COMP_IDX);
                              ELSIF S_CUR.PHANTOM = 'Y' AND S_CUR.SELECTION != ' ' THEN
                                V_ALT_COMP_FLG := S_CUR.SELECTION;
                              END IF;
                            END IF;
                            -- 2014-05-20 fw)ishiguro mod-end
                            -- 2014-04-24 fw)ishiguro mod-end

/* 2010/03/01 Fjcl)Shige MOD-START */
--                             BOM_PROC(BM.COMP_ITEM,BM.COMP_REV,BM.ALT_COMP,BM.COMP_QTY,BM.EFFBEG,BM.EFFEND,BM.BALLOON);
                            -- 2014-04-24 fw)ishiguro mod-start v2.001
--                           BOM_PROC(BM.COMP_ITEM,BM.COMP_REV,BM.ALT_COMP,BM.COMP_QTY,BM.EFFBEG,BM.EFFEND,BM.BALLOON,
--                                    BM.MAKE, BM.PHANTOM, BM.PLANNED, BM.MASTSCHED);
-- 2010/03/01 Fjcl)Shige MOD-END **
                            BOM_PROC(
                              BM.COMP_ITEM,
                              BM.COMP_REV,
                              BM.ALT_COMP,
                              BM.COMP_QTY,
                              BM.EFFBEG,
                              BM.EFFEND,
                              BM.BALLOON,
                              BM.MAKE,
                              BM.PHANTOM,
                              BM.PLANNED,
                              BM.MASTSCHED,
                              V_ALT_COMP_FLG);
                            -- 2014-04-24 fw)ishiguro mod-end

                            /* BOM_PROCでS_KEY_1に構成品のSORT用キーが追加されているので、退避したSORT用キーを復元 */
                            S_KEY_1 := S_SAVE_KEY;
                        END LOOP;
              END IF;

              /* [引数]SORT='B'：BALLOON順の場合 */
              IF P_SORT = 'B' THEN
                   /* 構成品の一覧を取得する */
                    FOR BM IN BOM_CUR3(P_CCN,P_BCR_TYPE,S_CUR.ITEM,S_CUR.REVISION,
                                       S_CUR.ALT,S_EFFDATE,P_INCL_ALT)
                        LOOP
                          /* SORT用キーの退避 */
                          S_SAVE_KEY:= S_KEY_1 ;

                          -- 2014-04-24 fw)ishiguro mod-start v2.001
                          V_ALT_COMP_FLG := ' ';
                          -- 2014-05-20 fw)ishiguro mod-start v2.002
--                        IF BM.ALT_COMP_FLG = 'Y'
--                            OR (S_CUR.PHANTOM = 'Y' AND S_CUR.SELECTION = 'Y')
--                        THEN
--                          V_ALT_COMP_FLG := 'Y';
--                        END IF;
                          IF P_ALT_COMP_MARK = 'Y' THEN
                            IF BM.ALT_COMP_FLG = 'Y' THEN
                              PR_GET_ALT_COMP_FLG(V_ALT_COMP_FLG, V_ALT_COMP_IDX);
                            ELSIF S_CUR.PHANTOM = 'Y' AND S_CUR.SELECTION != ' ' THEN
                              V_ALT_COMP_FLG := S_CUR.SELECTION;
                            END IF;
                          END IF;
                          -- 2014-05-20 fw)ishiguro mod-end
                          -- 2014-04-24 fw)ishiguro mod-end

/* 2010/03/01 Fjcl)Shige MOD-START */
--                            BOM_PROC(BM.COMP_ITEM,BM.COMP_REV,BM.ALT_COMP,BM.COMP_QTY,BM.EFFBEG,BM.EFFEND,BM.BALLOON);
                          -- 2014-04-24 fw)ishiguro mod-start v2.001
--                          BOM_PROC(BM.COMP_ITEM,BM.COMP_REV,BM.ALT_COMP,BM.COMP_QTY,BM.EFFBEG,BM.EFFEND,BM.BALLOON,
--                                   BM.MAKE, BM.PHANTOM, BM.PLANNED, BM.MASTSCHED);
-- 2010/03/01 Fjcl)Shige MOD-END **
                          BOM_PROC(
                            BM.COMP_ITEM,
                            BM.COMP_REV,
                            BM.ALT_COMP,
                            BM.COMP_QTY,
                            BM.EFFBEG,
                            BM.EFFEND,
                            BM.BALLOON,
                            BM.MAKE,
                            BM.PHANTOM,
                            BM.PLANNED,
                            BM.MASTSCHED,
                            V_ALT_COMP_FLG);
                          -- 2014-04-24 fw)ishiguro mod-end

                          /* BOM_PROCでS_KEY_1に構成品のSORT用キーが追加されているので、退避したSORT用キーを復元 */
                          S_KEY_1 := S_SAVE_KEY;
                        END LOOP;
              END IF;

<<NEXT>>
NULL;
/* 2010/03/01 Fjcl)Shige DEL-START */
--COMMIT;
/* 2010/03/01 Fjcl)Shige DEL-END */
END LOOP;

/* S_MLBOMのクリア */
DELETE S_MLBOM WHERE PROCESS_ID = P_PROCESS_ID;
/* 2010/03/01 Fjcl)Shige DEL-START */
--COMMIT;
/* 2010/03/01 Fjcl)Shige DEL-END */

/* 2010/03/01 Fjcl)Shige ADD-START */
/* S_MLTに展開したデータをS_MLBOMへコピーする */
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
                         ITM_SRCE_ITEM,  ITM_SRCE_REV,   SELECTION,  SEL_RULE_NAME, BALLOON)
    SELECT               PROCESS_ID,     KEY,            ITEM,       REVISION,  ALT,
                         BCR_ALT,        LVL_,           QTY,        ASSEM,     MANUAL,
                         COST,           MAKE,           EFFBEG,     EFFEND,    DESC_,
                         GRP_ID,         GRP_REV,        MASTSCHED,  PHANTOM,   PLANNED,
                         PROFORMA,       FEATURE_ID,     MODEL_ID,   PRP,       GEN_ITEM,
                         ITM_SRCE_ITEM,  ITM_SRCE_REV,   SELECTION,  SEL_RULE_NAME, BALLOON
    FROM     S_MLT
      WHERE    (PROCESS_ID = P_PROCESS_ID)
           AND (LVL_ <= 1);

    FOR V_LVL_COUNT IN 1..32 LOOP

      FOR MC IN MLBOM_CUR(P_PROCESS_ID, V_LVL_COUNT) LOOP
        IF MC.PHANTOM = 'Y' THEN
          INSERT INTO S_MLBOM (PROCESS_ID,     SML_BOM_KEY,    ITEM,       REVISION,  ALT,
                               BCR_ALT,        LVL_,           QTY,        ASSEM,     PARENT_COST_MANUAL,
                               COST,           ITEM_CCN_MAKE,  EFFBEG,     EFFEND,    DESC_,
                               GRP_ID,         GRP_REV,        MASTSCHED,  PHANTOM,   PLANNED,
                               PROFORMA,       FEATURE_ID,     MODEL_ID,   PRP,       GEN_ITEM,
                               ITM_SRCE_ITEM,  ITM_SRCE_REV,   SELECTION,  SEL_RULE_NAME, BALLOON)
          SELECT               PROCESS_ID,     KEY,            ITEM,       REVISION,  ALT,
                               BCR_ALT,        LVL_,           QTY,        ASSEM,     MANUAL,
                               COST,           MAKE,           EFFBEG,     EFFEND,    DESC_,
                               GRP_ID,         GRP_REV,        MASTSCHED,  PHANTOM,   PLANNED,
                               PROFORMA,       FEATURE_ID,     MODEL_ID,   PRP,       GEN_ITEM,
                               ITM_SRCE_ITEM,  ITM_SRCE_REV,   SELECTION,  SEL_RULE_NAME, BALLOON
          FROM     S_MLT
          WHERE    (PROCESS_ID = P_PROCESS_ID)
               AND (SUBSTR(KEY,1,4 * V_LVL_COUNT) = MC.SML_BOM_KEY)
               AND (LVL_ = V_LVL_COUNT + 1);
        END IF;
      END LOOP;
    END LOOP;

    DELETE FROM S_MLBOM
    WHERE   PROCESS_ID = P_PROCESS_ID
        AND LVL_ > 0
        AND PHANTOM = 'Y';

  ELSE
-- 2014-05-20 fw)ishiguro mod-start v2.002
--/* 2010/03/01 Fjcl)Shige ADD-END */
--/* 2010/03/01 Fjcl)Shige MOD-START */
----INSERT INTO S_MLBOM (PROCESS_ID,SML_BOM_KEY,ITEM,REVISION,ALT,BCR_ALT,LVL_,QTY,ASSEM,
----                     PARENT_COST_MANUAL,COST,ITEM_CCN_MAKE,EFFBEG,EFFEND,BALLOON)
--INSERT INTO S_MLBOM (PROCESS_ID,SML_BOM_KEY,ITEM,REVISION,ALT,BCR_ALT,LVL_,QTY,ASSEM,
--                     PARENT_COST_MANUAL,COST,ITEM_CCN_MAKE,EFFBEG,EFFEND,PHANTOM,PLANNED,MASTSCHED,BALLOON)
--/* 2010/03/01 Fjcl)Shige MOD-END */
--/* 2010/03/01 Fjcl)Shige MOD-START */
----SELECT MY_PROCESS_ID,KEY,ITEM,REVISION,ALT,BCR_ALT,LVL_,QTY,ASSEM,MANUAL,COST,MAKE,EFFBEG,EFFEND,BALLOON
----FROM S_MLT WHERE PROCESS_ID = MY_PROCESS_ID;
--SELECT MY_PROCESS_ID,KEY,ITEM,REVISION,ALT,BCR_ALT,LVL_,QTY,ASSEM,MANUAL,COST,MAKE,EFFBEG,EFFEND,PHANTOM,PLANNED,MASTSCHED,BALLOON
--FROM S_MLT WHERE PROCESS_ID = MY_PROCESS_ID;
/* 2010/03/01 Fjcl)Shige MOD-END */
    INSERT
      INTO S_MLBOM(
           PROCESS_ID,
           SML_BOM_KEY,
           ITEM,
           REVISION,
           ALT,
           BCR_ALT,
           LVL_,
           QTY,
           ASSEM,
           PARENT_COST_MANUAL,
           COST,
           ITEM_CCN_MAKE,
           EFFBEG,
           EFFEND,
           PHANTOM,
           PLANNED,
           MASTSCHED,
           SELECTION,
           BALLOON)
    SELECT MY_PROCESS_ID,
           KEY,
           ITEM,
           REVISION,
           ALT,
           BCR_ALT,
           LVL_,
           QTY,
           ASSEM,
           MANUAL,
           COST,
           MAKE,
           EFFBEG,
           EFFEND,
           PHANTOM,
           PLANNED,
           MASTSCHED,
           SELECTION,
           BALLOON
      FROM S_MLT
     WHERE PROCESS_ID = MY_PROCESS_ID;
-- 2014-05-20 fw)ishiguro mod-end
/* 2010/03/01 Fjcl)Shige ADD-START */
  END IF;
/* 2010/03/01 Fjcl)Shige ADD-END */

/* 2010/03/01 Fjcl)Shige DEL-START */
--COMMIT;
/* 2010/03/01 Fjcl)Shige DEL-END */

/* [引数]P_SUMMARY='Y'の場合、S_SUMQAVに品目単位で集約したデータを作成 */
IF P_SUMMARY = 'Y' THEN
        INSERT INTO S_SUMQAV (PROCESS_ID,ITEM,REVISION,TOTAL_REQD_QTY)
        SELECT PROCESS_ID,ITEM,REVISION,SUM(QTY)
        FROM S_MLT
        WHERE PROCESS_ID = MY_PROCESS_ID
        GROUP BY PROCESS_ID,ITEM,REVISION;
END IF;

/* 2010/03/01 Fjcl)Shige DEL-START */
--COMMIT;
/* 2010/03/01 Fjcl)Shige DEL-END */

/* S_MLTのクリア(先頭でも行っているが、不要データを削除している) */
/* 2010/03/01 Fjcl)Shige DEL-START */
--DELETE S_MLT WHERE PROCESS_ID = MY_PROCESS_ID;
--COMMIT;
/* 2010/03/01 Fjcl)Shige DEL-END */
END MAIN;

/* 2010/03/01 Fjcl)Shige MOD-START */
--PROCEDURE BOM_PROC(BM_COMP_ITEM BOM.COMP_ITEM%TYPE,BM_COMP_REV BOM.COMP_REV%TYPE,
--                   BM_ALT_COMP BOM.ALT_COMP%TYPE,BM_COMP_QTY BOM.COMP_QTY%TYPE,
--                   BM_EFFBEG BOM.EFFBEG%TYPE,BM_EFFEND BOM.EFFEND%TYPE,BM_BALLOON BOM.BALLOON%TYPE)
-- 2014-04-24 fw)ishiguro mod-start v2.001
--PROCEDURE BOM_PROC(BM_COMP_ITEM BOM.COMP_ITEM%TYPE,BM_COMP_REV BOM.COMP_REV%TYPE,
--                   BM_ALT_COMP BOM.ALT_COMP%TYPE,BM_COMP_QTY BOM.COMP_QTY%TYPE,
--                   BM_EFFBEG BOM.EFFBEG%TYPE,BM_EFFEND BOM.EFFEND%TYPE,BM_BALLOON BOM.BALLOON%TYPE,
--                   BM_MAKE ITEM_CCN.MAKE%TYPE, BM_PHANTOM ITEM_CCN.PHANTOM%TYPE,
--                   BM_PLANNED ITEM_CCN.PLANNED%TYPE, BM_MASTSCHED ITEM_CCN.MASTSCHED%TYPE)
--/* 2010/03/01 Fjcl)Shige MOD-END */
PROCEDURE BOM_PROC(
  BM_COMP_ITEM    BOM.COMP_ITEM%TYPE,
  BM_COMP_REV     BOM.COMP_REV%TYPE,
  BM_ALT_COMP     BOM.ALT_COMP%TYPE,
  BM_COMP_QTY     BOM.COMP_QTY%TYPE,
  BM_EFFBEG       BOM.EFFBEG%TYPE,
  BM_EFFEND       BOM.EFFEND%TYPE,
  BM_BALLOON      BOM.BALLOON%TYPE,
  BM_MAKE         ITEM_CCN.MAKE%TYPE,
  BM_PHANTOM      ITEM_CCN.PHANTOM%TYPE,
  BM_PLANNED      ITEM_CCN.PLANNED%TYPE,
  BM_MASTSCHED    ITEM_CCN.MASTSCHED%TYPE,
  -- 2014-05-20 fw)ishiguro mod-start v2.002
--BM_ALT_COMP_FLG VARCHAR2)
  BM_ALT_COMP_FLG VARCHAR2 DEFAULT ' ')
  -- 2014-05-20 fw)ishiguro mod-end
-- 2014-04-23 fw)ishiguro mod-end
IS
S_TEMP_QTY      S_MLT.QTY%TYPE;
           BEGIN
                       /* 構成品数の加算 */
                       S_COMP_SEQ := S_COMP_SEQ + 1;

                       /* 構成品総数の加算 */
                       S_TAIL := S_TAIL + 1;

                       IF S_START = 1 THEN
                           /* 開始位置＝１(部品表展開の指定品目)の場合、SORT用キーの先頭部分はNULL */
                            PART1 := NULL;
                       ELSE
                           /* 開始位置≠１(構成品目)の場合、SORT用キーの先頭部分は１から開始位置－１迄 */
                           PART1 := SUBSTR(S_KEY_1,1,S_START - 1);
                       END IF;

                           /* SORT用キーの中間部分は構成品数に左０詰(4Byte) */
                           PART2 := LPAD(S_COMP_SEQ,4,'0');

                           /* SORT用キーの最終部分は終了位置＋１から最後迄 */
                           PART3 := SUBSTR(S_KEY_1,S_END + 1);

                           /* SORT用キーの組立 */
                           S_KEY_1 := PART1 || PART2 || PART3;

                       IF S_ASSEM_QTY != 0 THEN
                          /* 構成数が設定されている場合は、子品目の数量＝親品目の数量×構成数 */
                          S_TEMP_QTY := S_CUR.QTY * BM_COMP_QTY;
                       ELSE
                          /* 構成数が設定されている場合は、子品目の数量＝構成数 */
                          S_TEMP_QTY := BM_COMP_QTY;
                       END IF;

   /* 構成品をS_MLTに追加 */
/* 2010/03/01 Fjcl)Shige MOD-START */
--   INSERT INTO S_MLT(PROCESS_ID,S_MLT_SEQ,KEY,ITEM,REVISION,ALT,BCR_ALT,LVL_,QTY,ASSEM,MANUAL,COST,
--                     MAKE,EFFBEG,EFFEND,NEXT,BALLOON)
--              VALUES(MY_PROCESS_ID,LPAD(TO_CHAR(S_TAIL),7,0),S_KEY_1,BM_COMP_ITEM,BM_COMP_REV,BM_ALT_COMP,
--                     ' ',S_NEXT_LEVEL,S_TEMP_QTY,' ',S_PARENT_MANUAL,0,' ',BM_EFFBEG,BM_EFFEND,' ',BM_BALLOON);
  -- 2014-04-24 fw)ishiguro mod-start v2.001
-- INSERT INTO S_MLT(PROCESS_ID,S_MLT_SEQ,KEY,ITEM,REVISION,ALT,BCR_ALT,LVL_,QTY,ASSEM,MANUAL,COST,
--                   MAKE,EFFBEG,EFFEND,NEXT,BALLOON,PHANTOM,PLANNED,MASTSCHED)
--            VALUES(MY_PROCESS_ID,LPAD(TO_CHAR(S_TAIL),7,0),S_KEY_1,BM_COMP_ITEM,BM_COMP_REV,BM_ALT_COMP,
--                   ' ',S_NEXT_LEVEL,S_TEMP_QTY,' ',S_PARENT_MANUAL,0,' ',BM_EFFBEG,BM_EFFEND,' ',BM_BALLOON,
--                   BM_PHANTOM, BM_PLANNED, BM_MASTSCHED );
-- 2010/03/01 Fjcl)Shige MOD-END **
  INSERT
    INTO S_MLT (
         PROCESS_ID,
         S_MLT_SEQ,
         KEY,
         ITEM,
         REVISION,
         ALT,
         BCR_ALT,
         LVL_,
         QTY,
         ASSEM,
         MANUAL,
         COST,
         MAKE,
         EFFBEG,
         EFFEND,
         NEXT,
         BALLOON,
         PHANTOM,
         PLANNED,
         MASTSCHED,
         SELECTION)
  VALUES (
         MY_PROCESS_ID,
         LPAD(TO_CHAR(S_TAIL), 7, 0),
         S_KEY_1,
         BM_COMP_ITEM,
         BM_COMP_REV,
         BM_ALT_COMP,
         ' ',
         S_NEXT_LEVEL,
         S_TEMP_QTY,
         ' ',
         S_PARENT_MANUAL,
         0,
         ' ',
         BM_EFFBEG,
         BM_EFFEND,
         ' ',
         BM_BALLOON,
         BM_PHANTOM,
         BM_PLANNED,
         BM_MASTSCHED,
         BM_ALT_COMP_FLG);
  -- 2014-04-23 fw)ishiguro mod-end

END BOM_PROC;

END C_X9103Q;
/
