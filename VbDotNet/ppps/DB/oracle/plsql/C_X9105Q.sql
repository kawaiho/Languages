CREATE OR REPLACE PACKAGE GLOVIA.C_X9105Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 部品表1段階正展開
  概要   : 指定品番について、部品表正展開を行う。
  名前   : C_X9105Q
  履歴   : C_X9103Qのパフォーマンスが悪いため、1段階正展開専用に焼き直し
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
               P_SERIAL_TRACE VARCHAR2 DEFAULT 'N',
               P_DMY_PASS              VARCHAR2,
               P_ML                    VARCHAR2,
               P_ALT_COMP_MARK         VARCHAR2 DEFAULT ' ');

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
    BM_ALT_COMP_FLG VARCHAR2 DEFAULT ' ');

END C_X9105Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_X9105Q  AS

S_CURRENT                NUMBER;
S_TAIL                   NUMBER;
S_NEXT_LEVEL             NUMBER;
S_COMP_SEQ               NUMBER;
S_KEY_1                  S_MLBOM.SML_BOM_KEY%TYPE;
S_SAVE_KEY               S_MLBOM.SML_BOM_KEY%TYPE;
S_START                  NUMBER;
S_END                    NUMBER;
PART1                    S_MLBOM.SML_BOM_KEY%TYPE;
PART2                    S_MLBOM.SML_BOM_KEY%TYPE;
PART3                    S_MLBOM.SML_BOM_KEY%TYPE;
S_EFFDATE                DATE;
S_ASSEM_QTY              NUMBER;
S_CUR                    S_MLT%ROWTYPE;
MY_PROCESS_ID            S_MLT.PROCESS_ID%TYPE;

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

/*************************************************/
/* メイン処理                                    */
/*************************************************/
PROCEDURE MAIN(P_PROCESS_ID     S_MLBOM.PROCESS_ID%TYPE,
               P_CCN                   CCN.CCN%TYPE,
               P_ITEM                  BOM.ITEM%TYPE,
               P_REVISION              BOM.REVISION%TYPE,
               P_BCR_TYPE              BOM.BCR_TYPE%TYPE,
               P_BCR_ALT               BOM.BCR_ALT%TYPE,
               P_ASSEM_QTY             VARCHAR2,              --構成数を文字で指定
               P_INCL_COST             VARCHAR2,              --使用しない
               P_INCL_ALT              VARCHAR2,              --使用しない
               P_EFFDATE               DATE,
               P_SUMMARY               VARCHAR2,              --使用しない
               P_SORT                  VARCHAR2,              --使用しない
               P_SERIAL_TRACE VARCHAR2 DEFAULT 'N',           --使用しない
               P_DMY_PASS              VARCHAR2,              --ダミーを透過する場合は'Y'を設定
               P_ML                    VARCHAR2,              --使用しない
               P_ALT_COMP_MARK         VARCHAR2 DEFAULT ' ')  --使用しない
IS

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
       AND (B.SERIAL_TRACE = DECODE(P_SERIAL_TRACE, 'N', B.SERIAL_TRACE, P_SERIAL_TRACE))
       AND B.CCN = A.CCN
       AND B.COMP_ITEM = A.ITEM
       AND B.COMP_REV = A.REVISION
     ORDER BY B.BOM_USEQ;


  V_ALT_COMP_FLG    VARCHAR2(1);     -- 作業用選択品フラグ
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

BEGIN

  /* PROCESS_IDの退避 */
  MY_PROCESS_ID := P_PROCESS_ID;

  /* S_MLTのクリア */
  DELETE FROM S_MLT WHERE PROCESS_ID = MY_PROCESS_ID;

  /* S_MLBOMのクリア */
  DELETE FROM S_MLBOM WHERE PROCESS_ID = MY_PROCESS_ID;

  /* 有効日付の設定 */
  IF P_EFFDATE = TO_DATE('01011800','MMDDYYYY') THEN
    S_EFFDATE := NULL;
  ELSE
    S_EFFDATE := P_EFFDATE;
  END IF;

  /* [引数]構成数を数値型に変換 */
  S_ASSEM_QTY := GLOVIA_TO_NUMBER(P_ASSEM_QTY);

  /* [引数]品目の従属情報を取得 */
  SELECT * INTO S_ITEMCCN FROM ITEM_CCN WHERE (CCN = P_CCN) AND (ITEM = P_ITEM) AND (REVISION = P_REVISION);

  /* 変数の初期化 */
  S_CURRENT := 0;
  S_TAIL := 1;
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

  /* 展開したデータを全て処理する迄繰り返し */
  WHILE S_TAIL > S_CURRENT LOOP

    /* 現在行の加算 */
    S_CURRENT := S_CURRENT + 1;


    ----------焼き直しの為、既存処理を踏襲しているが、1段階正展開時は1レコードずつ処理する必要はなく、ダミー品のみをloopさせた方が早くなります----------
    /* 現在行のデータをS_MLTから読み込む */
    /* [引数]データについてのみ、ダミーは関係なく検索、左記以外の検索した構成は再展開する為、ダミーのみを読み込む */
    IF S_CURRENT = 1 THEN
      SELECT * INTO S_CUR
      FROM S_MLT
      WHERE PROCESS_ID = MY_PROCESS_ID
        AND S_MLT_SEQ = LPAD(TO_CHAR(S_CURRENT),7,0)
      ;

    ELSE /* ダミーのみ再展開 */
      BEGIN
        SELECT * INTO S_CUR
        FROM S_MLT
        WHERE PROCESS_ID = MY_PROCESS_ID
          AND S_MLT_SEQ = LPAD(TO_CHAR(S_CURRENT),7,0)
          AND PHANTOM = 'Y';
      EXCEPTION
        WHEN OTHERS THEN
          --ダミー以外の構成品の場合はNDATAになるため読み飛ばし
          GOTO NEXT;
      END;
    END IF;

    /* ダミー品ではない構成品の場合は読み飛ばし */
    IF S_CUR.S_MLT_SEQ IS NULL THEN
      GOTO NEXT;
    END IF;

    /* レベルが32を超えていたら終了 */
    IF S_CUR.LVL_ > 32 THEN EXIT; END IF;

    /* 次レベルの設定 */
    S_NEXT_LEVEL := S_CUR.LVL_ + 1;

    /* 構成品レコード数のクリア */
    S_COMP_SEQ := 0;

    /* 現在行のSORT用キーを退避 */
    S_KEY_1 := S_CUR.KEY;

    /* SORT用キー組立用項目の設定 */
    /* 開始位置=現在行のレベル×４＋１ */
    S_START := S_CUR.LVL_ * 4 + 1;

    /* 終了位置=開始位置＋３ */
    S_END := S_START + 3;

    /* 構成品の一覧を取得する */
    FOR BM IN BOM_CUR(P_CCN,P_BCR_TYPE,S_CUR.ITEM,S_CUR.REVISION,
                      S_CUR.ALT,S_EFFDATE,P_INCL_ALT)
    LOOP
      /* SORT用キーの退避 */
      S_SAVE_KEY := S_KEY_1 ;

      V_ALT_COMP_FLG := ' ';
      IF P_ALT_COMP_MARK = 'Y' THEN
        IF BM.ALT_COMP_FLG = 'Y' THEN
          PR_GET_ALT_COMP_FLG(V_ALT_COMP_FLG, V_ALT_COMP_IDX);
        ELSIF S_CUR.PHANTOM = 'Y' AND S_CUR.SELECTION != ' ' THEN
          V_ALT_COMP_FLG := S_CUR.SELECTION;
        END IF;
      END IF;

      /* 取得した構成品をS_MLTに追加する */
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

      /* BOM_PROCでS_KEY_1に構成品のSORT用キーが追加されているので、退避したSORT用キーを復元 */
      S_KEY_1 := S_SAVE_KEY ;
    END LOOP;

    /* ダミー透過しない場合は1段階で終了 */
    IF P_DMY_PASS <> 'Y' THEN
      EXIT;
    END IF;

  <<NEXT>>
    NULL;

  END LOOP;

  /* 展開終了時にダミー品を削除する */
    IF P_DMY_PASS = 'Y' THEN
      DELETE FROM S_MLT
      WHERE PROCESS_ID = MY_PROCESS_ID
        AND PHANTOM = 'Y'
        AND S_MLT_SEQ <> '0000001'
      ;
    END IF;

  /* S_MLBOMのクリア */
  DELETE FROM S_MLBOM WHERE PROCESS_ID = P_PROCESS_ID;

  /* S_MLTに展開したデータをS_MLBOMへコピーする */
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

  /* S_MLTのクリア */
  DELETE FROM S_MLT WHERE PROCESS_ID = MY_PROCESS_ID;

END MAIN;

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
  BM_ALT_COMP_FLG VARCHAR2 DEFAULT ' ')
IS
S_TEMP_QTY  S_MLT.QTY%TYPE;

BEGIN

  /********** ソート用キー作成 START**********/
    /* 構成品レコード数の加算 */
    S_COMP_SEQ := S_COMP_SEQ + 1;

    /* 構成品レコード総数の加算 */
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
  /********** ソート用キー作成 END**********/

  IF S_ASSEM_QTY != 0 THEN
      /* 構成数が設定されている場合は、子品目の数量＝親品目の数量×構成数 */
      S_TEMP_QTY := S_CUR.QTY * BM_COMP_QTY;
  ELSE
      /* 構成数が設定されていない場合は、子品目の数量＝構成数 */
      S_TEMP_QTY := BM_COMP_QTY;
  END IF;

  /* 構成品をS_MLTに追加 */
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
         ' ',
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

END BOM_PROC;

END C_X9105Q;
/
