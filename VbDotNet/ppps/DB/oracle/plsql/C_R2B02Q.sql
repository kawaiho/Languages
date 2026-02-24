create or replace
PACKAGE C_R2B02Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : GloviaG2用生産部品正展開モジュール
  概要   : 指定された親品番情報を元に部品表を検索し、子部品の一覧を検索する機能
  引数   : P_PROCESS_ID         :プロセスID                                8桁で1処理単位で一意となりえるIDを指定
           P_CCN                :会社コード                                CCNを指定
           P_ITEM               :品番                                      親となるITEMを指定
           P_REVISION           :版数                                      親となるREVISIONを指定
           P_BCR_TYPE           :BCR種別                                   ’CUR’固定
           P_BCR_ALT            :代替                                      使用しないパラメータ
           P_ASSEM_QTY          :構成数                                    使用数を設定  ※今回は1固定
           P_INCL_COST          :コスト計算                                使用しないパラメータ
           P_INCL_ALT           :代替構成品計算                            使用しないパラメータ
           P_EFFDATE            :有効日                                    展開の基準となる日を指定
           P_EFFECTIVEDATE_KBN  :日付適用区分            デフォルト  ’2’ 画面検索条件  (1:以前 2:その日 3:以降)
           P_SUMMARY            :合計計算                デフォルト  NULL  'Y'の場合、員数は積算値とする
           P_SORT               :ソート指定              デフォルト  NULL  画面検索条件  (C:構成品目・版数順/U:USEQ順)
           P_SERIAL_TRACE       :シリアルトレース指定    デフォルト  NULL  使用しないパラメータ
           P_DMY_PASS           :ダミー透過指定          デフォルト  NULL  ファントム品を対象とするか否かの指定（Y：ファントム品なし)
           P_ML                 :多段階展開指定          デフォルト  M     1段階か多段階の指定（S：１段展開、M：多段展開）
           P_STATUS             :ステータス              デフォルト  FIX   画面に指定された検索条件（W1：ワーク１、W2：ワーク２、FIX：承認済）
           P_BATTERYCLASS       :電池区分                デフォルト  NULL  画面に指定された検索条件  ※未設定も可
           P_BATTERYMAJORCLASS  :電池大区分              デフォルト  NULL  画面に指定された検索条件  ※未設定も可
           P_FACTORY            :生産工場                デフォルト  NULL  画面に指定された検索条件  ※未設定も可
           P_ALT_PRI            :代表品番                デフォルト  NULL  'Y'の場合代表品番に[00]を設定  ※未設定も可
           P_TOPINV_CHK         :トップ品番有効チェック  デフォルト  NULL  'Y'の場合トップ品番の有効チェックを実施  ※未設定も可


  名前   : C_R2B02Q
  履歴   :
    2017-11-15  CR)Hayakawa   V1.000    流用新規作成（流用元：C_R2B01Q）
    2018-02-12  FJ)Shige      V1.001    修正   P_SUMMARY='Y'の場合、員数は積算値とする
    2018-02-16  FJ)Agata      V1.002    修正   P_ML=Sの場合の展開ロジック見直し(モジュールを繋げた後に更に下位を展開しない)
    2018-02-16  FJ)Agata      V1.003    修正   親がDEVELOP_FROMの場合は処理順に優先順位を設定する
    2018-03-12  FJ)Agata      V1.004    修正   ダミーパスが無効な場合のみ、親が同一の選択品番の場合以外は優先順位をリセットする
    2018-03-14  FJ)Agata      V1.005    修正   再展開時にLVが繰り上がる現象を修正
    2018-03-16  FJ)Agata      V1.006    修正   再展開時の優先度設定順位を修正。再展開時の抽出条件から構成の存在有無を削除。
    2018-03-30  FJ)Agata      V1.007    修正   P_ALT_PRI='Y'の場合、代表品番に[00]を設定。
    2018-03-30  FJ)Agata      V1.008    修正   S_MLBOM_KEYの採番ルールを変更。
    2018-04-04  FJ)Agata      V1.009    修正   P_ML=Sの場合の展開ロジック見直し(DEVELOP_FROMがダミー品番の場合下位を展開しない)
    2018-04-13  FJ)Agata      V1.010    修正   SELECTIONの採番ルールを変更
    2018-04-16  FJ)Agata      V1.011    修正   INS_BOM_DISP_ORDERの並び順をBOM_USEQからDISP_ORDER(USER_ALPHA2の1から10桁)に変更
    2018-04-23  FJ)Agata      V1.012    修正   INS_BOM_DISP_ORDERの並び順をDISP_ORDERにITEM_REVISIONを追加
    2018-05-14  FJ)Agata      V1.013    修正   P_TOPINV_CHK(Y：有効)をパラメータに追加し、トップ品番の有効チェックをオプション化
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
               P_EFFECTIVEDATE_KBN     VARCHAR2 DEFAULT '2',
               P_SUMMARY               VARCHAR2 DEFAULT NULL,
               P_SORT                  VARCHAR2 DEFAULT NULL,
               P_SERIAL_TRACE          VARCHAR2 DEFAULT NULL,
               P_DMY_PASS              VARCHAR2 DEFAULT NULL,
               P_ML                    VARCHAR2 DEFAULT 'M',
               P_STATUS                VARCHAR2 DEFAULT 'FIX',
               P_BATTERYCLASS          VARCHAR2 DEFAULT NULL,
               P_BATTERYMAJORCLASS     VARCHAR2 DEFAULT NULL,
               P_FACTORY               VARCHAR2 DEFAULT NULL,
               P_ALT_PRI               VARCHAR2 DEFAULT NULL,
               P_TOPINV_CHK            VARCHAR2 DEFAULT NULL);-- 2018-05-14 V1.012 ADD by FJ)Agata

PROCEDURE INS_BOM_ITEMREV(  iP_PROCESS_ID            S_MLBOM.PROCESS_ID%TYPE,
                            iP_ITEM                  BOM.ITEM%TYPE,
                            iP_REVISION              BOM.REVISION%TYPE,
                            iP_BCR_TYPE              BOM.BCR_TYPE%TYPE,
                            iP_EFFDATE               DATE,
                            iP_EFFECTIVEDATE_KBN     VARCHAR2,
                            iP_SUMMARY               VARCHAR2,  -- 2018-02-12 V1.001 ADD by FJ)Shige
                            iP_DMY_PASS              VARCHAR2,
                            iP_ML                    VARCHAR2,
                            iP_STATUS                VARCHAR2,
                            iSML_BOM_KEY             VARCHAR2 DEFAULT NULL,
                            iLVL_                    NUMBER   DEFAULT -1);

PROCEDURE INS_BOM_DISP_ORDER(iP_PROCESS_ID            S_MLBOM.PROCESS_ID%TYPE,
                            iP_ITEM                  BOM.ITEM%TYPE,
                            iP_REVISION              BOM.REVISION%TYPE,
                            iP_BCR_TYPE              BOM.BCR_TYPE%TYPE,
                            iP_EFFDATE               DATE,
                            iP_EFFECTIVEDATE_KBN     VARCHAR2,
                            iP_SUMMARY               VARCHAR2,  -- 2018-02-12 V1.001 ADD by FJ)Shige
                            iP_DMY_PASS              VARCHAR2,
                            iP_ML                    VARCHAR2,
                            iP_STATUS                VARCHAR2,
                            iSML_BOM_KEY             VARCHAR2 DEFAULT NULL,
                            iLVL_                    NUMBER   DEFAULT -1);

END C_R2B02Q;
/
create or replace
PACKAGE BODY C_R2B02Q AS

/*************************************************/
/* メイン処理                                    */
/*************************************************/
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
               P_EFFECTIVEDATE_KBN     VARCHAR2 DEFAULT '2',
               P_SUMMARY               VARCHAR2 DEFAULT NULL,
               P_SORT                  VARCHAR2 DEFAULT NULL,
               P_SERIAL_TRACE          VARCHAR2 DEFAULT NULL,
               P_DMY_PASS              VARCHAR2 DEFAULT NULL,
               P_ML                    VARCHAR2 DEFAULT 'M',
               P_STATUS                VARCHAR2 DEFAULT 'FIX',
               P_BATTERYCLASS          VARCHAR2 DEFAULT NULL,
               P_BATTERYMAJORCLASS     VARCHAR2 DEFAULT NULL,
               P_FACTORY               VARCHAR2 DEFAULT NULL,
               P_ALT_PRI               VARCHAR2 DEFAULT NULL,
               P_TOPINV_CHK            VARCHAR2 DEFAULT NULL) IS -- 2018-05-14 V1.012 ADD by FJ)Agata

    vITEM                               S_MLBOM.ITEM%TYPE;
    vREVISION                           S_MLBOM.REVISION%TYPE;
    nBomCount                           NUMBER;
    nItemInvalidCheck                           NUMBER;
    vEFFDATE                            VARCHAR2(8);
    --品目マスタから読み替える品番の一覧を取得するためのカーソル
    CURSOR CUR_YOMIKAE (
                         iP_PROCESS_ID        S_MLBOM.PROCESS_ID%TYPE,
                         iP_BATTERYMAJORCLASS VARCHAR2,
                         iP_BATTERYCLASS      VARCHAR2,
                         iP_FACTORY           VARCHAR2,
                         iP_ITEM              BOM.ITEM%TYPE,
                         iP_REVISION          BOM.REVISION%TYPE,
                         iP_EFFDATE           VARCHAR2,
                         iP_EFFECTIVEDATE_KBN VARCHAR2,
                         iP_STATUS            VARCHAR2
                          ) IS
        WITH SUB1 AS (
        SELECT DECODE(A.ALT,' ','00',A.ALT) ALT -- 2018-03-30 V1.009 ADD by FJ)AGATA
              ,A.ITEM
              ,A.REVISION
              ,B1.HPL
              ,C.USER_ALPHA3
              ,A.LVL_
              ,A.SML_BOM_KEY
              ,B2.PHANTOM
-- 2018-02-16 MOD-S by FJ)Agata V1.002
              ,A.QTY
              ,A.ITM_SRCE_ITEM
              ,A.ITM_SRCE_REV
          FROM S_MLBOM A
              ,ITEM B1
              ,ITEM_CCN B2
              ,HPL C
         WHERE A.PROCESS_ID = iP_PROCESS_ID
           AND A.PLANNED = 'Y'
           AND A.MASTSCHED = '1'
           AND A.ITEM = B1.ITEM
           AND A.REVISION = B1.REVISION
           AND B2.ITEM = B1.ITEM
           AND B2.REVISION = B1.REVISION
           AND B1.HPL = C.HPL(+)
           -- 2018-04-03 ADD-S by FJ)Agata V1.009
           AND ( A.PHANTOM = 'Y' OR NVL(P_ML, ' ') <> 'S')
           -- 2018-04-03 ADD-E by FJ)Agata V1.009
        )
-- 2018-03-16 MOD-S by FJ)Agata V1.006
        SELECT ALT                                 -- 2018-03-30 V1.009 ADD by FJ)AGATA
             , ITEM
             , REVISION
             , LVL_
             , SML_BOM_KEY || LPAD(ROWNUM,4,0) AS SML_BOM_KEY_2
             , SML_BOM_KEY
             , PHANTOM
             , QTY
             , ITM_SRCE_ITEM
             , ITM_SRCE_REV
             , SUB1_ITEM
             , SUB1_REV
             , EFFBEG
             , EFFEND
          FROM (
          SELECT SUB1.ALT                         -- 2018-03-30 V1.009 ADD by FJ)AGATA
                ,D1.ITEM
                ,D1.REVISION
                ,SUB1.LVL_ + 1 AS LVL_
                --,SUB1.SML_BOM_KEY || LPAD(ROWNUM,4,0) AS SML_BOM_KEY_2
-- 2018-03-16 MOD-E by FJ)Agata V1.006
                ,SUB1.SML_BOM_KEY
                ,SUB1.PHANTOM
-- 2018-02-16 MOD-E by FJ)Agata V1.002
                ,SUB1.QTY
                ,SUB1.ITM_SRCE_ITEM
                ,SUB1.ITM_SRCE_REV
                ,SUB1.ITEM AS SUB1_ITEM
                ,SUB1.REVISION AS SUB1_REV
                ,CASE SUBSTR(D2.USER_ALPHA2,2,8)
                  WHEN NULL THEN NULL
                  WHEN '        ' THEN NULL
                  ELSE TO_DATE(SUBSTR(D2.USER_ALPHA2,2,8), 'YYYYMMDD') END AS EFFBEG /* EFFBEG */
                ,CASE SUBSTR(D2.USER_ALPHA2,10,8)
                  WHEN NULL THEN NULL
                  WHEN '        ' THEN NULL
                  ELSE TO_DATE(SUBSTR(D2.USER_ALPHA2,10,8), 'YYYYMMDD') END AS EFFEND /* EFFEND */
            FROM SUB1
                ,ITEM D1
                ,ITEM_CCN D2
                ,HPL     E
           WHERE SUBSTR(D2.USER_ALPHA2,19,1) = 'Y' /* DEVELOPED_TO */
             AND D2.ITEM = D1.ITEM
             AND D2.REVISION = D1.REVISION
             AND (
                   (NVL(iP_BATTERYMAJORCLASS,' ') = ' ' AND SUB1.HPL = D1.HPL)
                OR
                   (NVL(iP_BATTERYMAJORCLASS,' ') = 'Y' AND SUB1.USER_ALPHA3 = E.USER_ALPHA3 AND D1.HPL = NVL(iP_BATTERYCLASS,D1.HPL))
                  )
             AND E.HPL = D1.HPL
-- 2018-03-16 DEL-S by FJ)Agata V1.006
--           AND EXISTS (
--                       SELECT 1
--                         FROM BOM
--                        WHERE BOM.ITEM = D1.ITEM AND BOM.REVISION = D1.REVISION
--                       )
-- 2018-03-16 DEL-E by FJ)Agata V1.006
  -- start 再展開TOの品目は有効日チェックを行う。
             AND (
                  (SUBSTR(D2.USER_ALPHA2,1,1) = '0') /* SWITCHING_DIV */
                  OR
                  (SUBSTR(D2.USER_ALPHA2,1,1) = '1'
                   AND
                   ((NVL(iP_EFFECTIVEDATE_KBN,' ') = '1' AND NVL(TRIM(SUBSTR(D2.USER_ALPHA2,2,8)) , '19000101') <= iP_EFFDATE)
                     OR
                    (NVL(iP_EFFECTIVEDATE_KBN,' ') = '2' AND NVL(TRIM(SUBSTR(D2.USER_ALPHA2,2,8)) , '19000101') <= iP_EFFDATE AND NVL(TRIM(SUBSTR(D2.USER_ALPHA2,10,8)) , '20991231') >= iP_EFFDATE)
                     OR
                    (NVL(iP_EFFECTIVEDATE_KBN,' ') = '3' AND NVL(TRIM(SUBSTR(D2.USER_ALPHA2,10,8)) , '20991231') >= iP_EFFDATE))
                  )
                 )
             AND (
                      (NVL(iP_FACTORY,' ') <> ' '
                          AND EXISTS (
                                  SELECT
                                      *
                                  FROM
                                      C_R106D E
                                  WHERE
                                      E.ITEM     = D1.ITEM
                                  AND E.REVISION = D1.REVISION
                                  AND E.MAS_LOC  = iP_FACTORY
                                 )
                      ) OR
                      (
                      NVL(iP_FACTORY,' ') = ' '
                      )
                  )
            ORDER BY
                D1.ITEM
               ,D1.REVISION DESC
          );

    --再展開後、LOOPが存在するか確認するカーソル
    CURSOR CUR_CHKLOOP (
                         iP_PROCESS_ID        S_MLBOM.PROCESS_ID%TYPE
                          ) IS
    WITH
    disS_MLBOM AS (
        SELECT
             DISTINCT
             PROCESS_ID
            ,ITM_SRCE_ITEM
            ,ITM_SRCE_REV
            ,ITEM
            ,REVISION
        FROM
            S_MLBOM
        WHERE
            PROCESS_ID  = iP_PROCESS_ID
    ),
    REC(LVL,PROCESS_ID,ITEM,REVISION,COMP_ITEM,COMP_REV)AS(
        SELECT 2
              ,X.PROCESS_ID
              ,X.ITM_SRCE_ITEM
              ,X.ITM_SRCE_REV
              ,X.ITEM
              ,X.REVISION
          FROM S_MLBOM X
         WHERE X.PROCESS_ID  = iP_PROCESS_ID
           AND X.SML_BOM_KEY = '0000'
         UNION ALL
        SELECT A.LVL+1
              ,P.PROCESS_ID
              ,P.ITM_SRCE_ITEM
              ,P.ITM_SRCE_REV
              ,P.ITEM
              ,P.REVISION
          FROM REC A
              ,disS_MLBOM P
         WHERE A.PROCESS_ID = P.PROCESS_ID
           AND A.COMP_ITEM  = P.ITM_SRCE_ITEM
           AND A.COMP_REV   = P.ITM_SRCE_REV
        )
        SEARCH DEPTH FIRST BY ITEM,REVISION SET SORTKEY
        CYCLE COMP_ITEM , COMP_REV SET ISLOOP TO 'Y' DEFAULT 'N'
        SELECT *
          FROM REC
         WHERE ISLOOP = 'Y';

    --選択グループを付与するループに使用
    CURSOR CUR_SELGRLOOP (
                         iP_PROCESS_ID        S_MLBOM.PROCESS_ID%TYPE
                          ) IS
    SELECT s.SML_BOM_KEY
         , s.ALT                   -- 2018-03-30 V1.009 ADD by FJ)AGATA
         , s.ITEM
         , s.REVISION
         , s.ITM_SRCE_ITEM
         , s.ITM_SRCE_REV
         , s.LVL_
         , s.PHANTOM
         , s.MASTSCHED LEAF
         , SUBSTR(i.USER_ALPHA2,18,1) PP_DEVELOPMENT_FROM
         , i.USER2 PP_USER2
      FROM S_MLBOM s
      JOIN ITEM_CCN i
        ON i.ITEM = s.ITM_SRCE_ITEM
       AND i.REVISION = s.ITM_SRCE_REV
     WHERE PROCESS_ID  = iP_PROCESS_ID
-- 2018-03-30 MOD-S by FJ)Agata V1.009
    --ORDER BY 1
-- 2018-04-13 MOD-S by FJ)Agata V1.010
--    ORDER BY 2,3,4 desc
    ORDER BY 10,5,6 desc,2
-- 2018-04-13 MOD-E by FJ)Agata V1.010
-- 2018-03-30 MOD-E by FJ)Agata V1.009
    ;

    V_ALT_COMP_FLG    VARCHAR2(1);                              -- 作業用選択品フラグ
    V_ALT_COMP_IDX    NUMBER(2) := 0;                           -- 作業用選択品文字列インデクス
    C_ALT_COMP_CHARS  CONSTANT VARCHAR2(62) := '123456789' ||
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz'; -- 選択品文字列
    --V_PP_USER2        VARCHAR2(1);
    --V_LVL             NUMBER;
    V_ITM_SRCE_ITEM   BOM.ITEM%TYPE := ' ';
    V_ITM_SRCE_REV    BOM.REVISION%TYPE := ' ';
-- 2018-03-12 MOD-S by FJ)Agata V1.004
    V_M_ITM_SRCE_ITEM BOM.ITEM%TYPE := ' ';
    V_M_ITM_SRCE_REV  BOM.REVISION%TYPE := ' ';
-- 2018-03-12 MOD-E by FJ)Agata V1.004

-- 2018-02-16 MOD-S by FJ)Agata V1.003
    V_ALT_CNT         NUMBER(2) := 0;                           -- モジュール優先順設定用カウンタ
    C_ALT_PRI         CONSTANT VARCHAR2(1) := ' ';              -- モジュール優先順1件目に設定する値
-- 2018-02-16 MOD-E by FJ)Agata V1.003

-- 2018-03-30 MOD-S by FJ)Agata V1.007
    C_ALT_PRI_ZERO    CONSTANT VARCHAR2(2) := '00';              -- モジュール優先順1件目に設定する値(P_ALT_PRIがYの場合)
-- 2018-03-30 MOD-E by FJ)Agata V1.007

    -- 内部プロシジャ：
    --   選択品文字を取得、設定する。
    PROCEDURE PR_GET_ALT_COMP_FLG(
      P_ALT_COMP_FLG  IN OUT VARCHAR2,
      P_ALT_COMP_IDX  IN OUT NUMBER)
    IS
    BEGIN

      P_ALT_COMP_IDX := P_ALT_COMP_IDX + 1;
      IF P_ALT_COMP_IDX > 61 THEN
        P_ALT_COMP_IDX := 1;
      END IF;
      P_ALT_COMP_FLG := SUBSTR(C_ALT_COMP_CHARS, P_ALT_COMP_IDX, 1);

    END PR_GET_ALT_COMP_FLG;

BEGIN
    vEFFDATE := TO_CHAR(P_EFFDATE, 'YYYYMMDD');

    --2．部品表正展開ワークの削除
    DELETE S_MLBOM WHERE PROCESS_ID = P_PROCESS_ID ;

    --3．親レコードの作成
    --1)    部品表正展開ワークへの親レコードの登録
    INSERT INTO S_MLBOM
        (
            PROCESS_ID
           ,SML_BOM_KEY
           ,ITEM
           ,REVISION
           ,ALT
           ,BCR_ALT
           ,LVL_
           ,QTY
           ,ITEM_CCN_MAKE
           ,EFFBEG
           ,EFFEND
           ,PLANNED
        )
        SELECT
            --パラメータ．プロセスID
             P_PROCESS_ID
            --「0000」固定
            ,'0000'
            --パラメータ.品目
            ,P_ITEM
            --パラメータ.版数
            ,P_REVISION
            --空白1文字
            ,' '
            --空白1文字
            ,' '
            --1
-- 2018-02-16 MOD by FJ)Agata V1.002
            --,1
            ,0
            --パラメータ.数量
            ,P_ASSEM_QTY
            ,ITC.MAKE
            -- EFFBEG
            ,CASE SUBSTR(ITC.USER_ALPHA2,2,8)
              WHEN NULL THEN NULL
              WHEN '        ' THEN NULL
              ELSE TO_DATE(SUBSTR(ITC.USER_ALPHA2,2,8) , 'YYYYMMDD') END AS EFFBEG /* EFFBEG */
            -- EFFEND
            ,CASE SUBSTR(ITC.USER_ALPHA2,10,8)
              WHEN NULL THEN NULL
              WHEN '        ' THEN NULL
              ELSE TO_DATE(SUBSTR(ITC.USER_ALPHA2,10,8) , 'YYYYMMDD') END AS EFFEND /* EFFEND */
            -- 再展開FROM
            ,NVL(SUBSTR(ITC.USER_ALPHA2,18,1) , ' ') AS DEVELOPED_FROM
        FROM
            ITEM_CCN ITC
        WHERE
            ITC.ITEM     = P_ITEM
        AND ITC.REVISION = P_REVISION
        ;

	IF NVL(P_TOPINV_CHK,' ') = 'Y' THEN -- 2018-05-14 ADD by FJ)Agata V1.012
        --Top品番の有効日チェック
        SELECT
            count(1)
        INTO
            nItemInvalidCheck
        FROM
            ITEM_CCN D
        WHERE  (
                    (SUBSTR(D.USER_ALPHA2,1,1) = '0')
                    OR
                    (SUBSTR(D.USER_ALPHA2,1,1) = '1'
                     AND
                     ((NVL(P_EFFECTIVEDATE_KBN,' ') = '1' AND NVL(TRIM(SUBSTR(D.USER_ALPHA2,2,8)) , '19000101') <= vEFFDATE)
                       OR
                      (NVL(P_EFFECTIVEDATE_KBN,' ') = '2' AND NVL(TRIM(SUBSTR(D.USER_ALPHA2,2,8)) , '19000101') <= vEFFDATE AND NVL(TRIM(SUBSTR(D.USER_ALPHA2,10,8)) , '20991231') >= vEFFDATE)
                       OR
                      (NVL(P_EFFECTIVEDATE_KBN,' ') = '3' AND NVL(TRIM(SUBSTR(D.USER_ALPHA2,10,8)) , '20991231') >= vEFFDATE))
                    )
                   )
        AND ITEM          = P_ITEM
        AND REVISION      = P_REVISION;
    
        --１件だった場合、処理終了
        IF nItemInvalidCheck = 0 THEN
            RETURN;
        END IF;
	END IF;                             -- 2018-05-14 ADD by FJ)Agata V1.012

    --4．子レコードの作成
      --①号口部品表の項目の親、子品目のうち、子品目を検索する条件を設定します。
      --②検索したデータを部品表正展開ワークへ追加
    IF NVL(P_SORT,' ') = 'C' THEN
        --C:構成品目・版数順
        INS_BOM_ITEMREV(   P_PROCESS_ID
                            ,P_ITEM
                            ,P_REVISION
                            ,P_BCR_TYPE
                            ,P_EFFDATE
                            ,P_EFFECTIVEDATE_KBN
                            ,P_SUMMARY  -- 2018-02-12 V1.001 ADD by FJ)Shige
                            ,P_DMY_PASS
                            ,P_ML
                            ,P_STATUS
                            );
    ELSE
        --U:DISP_ORDER順
        INS_BOM_DISP_ORDER(   P_PROCESS_ID
                            ,P_ITEM
                            ,P_REVISION
                            ,P_BCR_TYPE
                            ,P_EFFDATE
                            ,P_EFFECTIVEDATE_KBN
                            ,P_SUMMARY  -- 2018-02-12 V1.001 ADD by FJ)Shige
                            ,P_DMY_PASS
                            ,P_ML
                            ,P_STATUS
                            );
    END IF;

    --パラメータに指定された品目自身が末端かどうかを調べる。
    --S_MLBOMの件数を取得
    SELECT
        COUNT(*)
    INTO
        nBomCount
    FROM
        S_MLBOM
    WHERE
        PROCESS_ID = P_PROCESS_ID;

    --１件だった場合、末端と判定
    IF nBomCount = 1 THEN
        UPDATE S_MLBOM
        SET
            MASTSCHED = '1'
        WHERE
            PROCESS_ID    = P_PROCESS_ID
        AND ITEM          = P_ITEM
        AND REVISION      = P_REVISION;
    END IF;

    --③号口部品表では繋がっていないデータを再度構成展開する処理
    FOR vRec IN CUR_YOMIKAE( P_PROCESS_ID
                            ,P_BATTERYMAJORCLASS
                            ,P_BATTERYCLASS
                            ,P_FACTORY
                            ,P_ITEM
                            ,P_REVISION
                            ,vEFFDATE
                            ,P_EFFECTIVEDATE_KBN
                            ,P_STATUS
                            )
    LOOP

        --カーソルで取得したデータを部品表正展開ワークへ追加
        INSERT INTO S_MLBOM
            (
                PROCESS_ID
               ,SML_BOM_KEY
               ,ITEM
               ,REVISION
               ,ALT
               ,BCR_ALT
               ,LVL_
               ,QTY
               ,ITEM_CCN_MAKE
               ,EFFBEG
               ,EFFEND
               ,ITM_SRCE_ITEM
               ,ITM_SRCE_REV

            ) VALUES (
               P_PROCESS_ID
               -- 2018-03-30 MOD-S by FJ)Agata V1.007
               --,vRec.SML_BOM_KEY_2 || '0000'
               ,vRec.SML_BOM_KEY_2-- || '0000'
               -- 2018-03-30 MOD-E by FJ)Agata V1.007
               ,vRec.ITEM
               ,vRec.REVISION
               -- 2018-03-30 MOD-S by FJ)Agata V1.009
               --,' '
               ,vRec.ALT
               -- 2018-03-30 MOD-E by FJ)Agata V1.009
               ,' '
               ,vRec.LVL_
-- 2018-02-16 MOD by FJ)Agata V1.002
               --,1
               ,CASE WHEN NVL(P_DMY_PASS,' ') = 'Y'  THEN vRec.QTY ELSE 1 END
               ,vRec.PHANTOM
               ,vRec.EFFBEG
               ,vRec.EFFEND
               ,vRec.SUB1_ITEM
               ,vRec.SUB1_REV

            );
-- 2018-02-16 MOD-S by FJ)Agata V1.002
        IF NVL(P_ML,' ') <> 'S' THEN
            IF NVL(P_SORT,' ') = 'C' THEN

            --正展開を実施
            --再起WITH句を使用して,階層検索を行う
                --C:構成品目・版数順
                INS_BOM_ITEMREV(   P_PROCESS_ID
                                    ,vRec.ITEM
                                    ,vRec.REVISION
                                    ,P_BCR_TYPE
                                    ,P_EFFDATE
                                    ,P_EFFECTIVEDATE_KBN
                                    ,P_SUMMARY  -- 2018-02-12 V1.001 ADD by FJ)Shige
                                    ,P_DMY_PASS
                                    ,P_ML
                                    ,P_STATUS
                                    ,vREC.SML_BOM_KEY_2
                                    -- 2018-03-14 MOD-S by FJ)Agata V1.005
                                    --,vREC.LVL_
                                    ,vREC.LVL_ + 1
                                    -- 2018-03-14 MOD-E by FJ)Agata V1.005
                                    );
            ELSE
                --U:DISP_ORDER順
                INS_BOM_DISP_ORDER(   P_PROCESS_ID
                                    ,vRec.ITEM
                                    ,vRec.REVISION
                                    ,P_BCR_TYPE
                                    ,P_EFFDATE
                                    ,P_EFFECTIVEDATE_KBN
                                    ,P_SUMMARY  -- 2018-02-12 V1.001 ADD by FJ)Shige
                                    ,P_DMY_PASS
                                    ,P_ML
                                    ,P_STATUS
                                    ,vREC.SML_BOM_KEY_2
                                    -- 2018-03-14 MOD-S by FJ)Agata V1.005
                                    --,vREC.LVL_
                                    ,vREC.LVL_ + 1
                                    -- 2018-03-14 MOD-E by FJ)Agata V1.005
                                    );
            END IF;
        END IF;
    END LOOP;
-- 2018-02-16 MOD-E by FJ)Agata V1.002

    --再展開後のLOOPチェック
    --BOMKEY=0000でS_MLBOMを正展開。ISLOOP＝Yのレコードを取得する。
    FOR vRec IN CUR_CHKLOOP( P_PROCESS_ID
                            )
    LOOP

        --取得したレコードのSML_BOM_KEYでPRP（ISLOOPの判定項目）をYに更新する。
        UPDATE S_MLBOM
        SET
            PRP = 'Y'
        WHERE
            PROCESS_ID    = P_PROCESS_ID
        AND LVL_          = vRec.LVL
        AND ITM_SRCE_ITEM = vRec.ITEM
        AND ITM_SRCE_REV  = vRec.REVISION
        AND ITEM          = vRec.COMP_ITEM
        AND REVISION      = vRec.COMP_REV;

    END LOOP;

    --選択グループを付与するループ
    FOR vRec IN CUR_SELGRLOOP( P_PROCESS_ID
                            )
    LOOP
        IF NVL(P_DMY_PASS,' ') = 'Y' AND vRec.PHANTOM = 'Y' THEN
            --ダミー品の場合は削除する。
            DELETE S_MLBOM
            WHERE  PROCESS_ID    = P_PROCESS_ID
            AND    SML_BOM_KEY   = vRec.SML_BOM_KEY;
        END IF;

        IF vRec.PP_DEVELOPMENT_FROM = 'Y' THEN
            --親がDEVELOP_FROMの場合はモジュールと判断し選択グループを0に更新する。
            UPDATE S_MLBOM
            SET    SELECTION = '0'
            WHERE  PROCESS_ID    = P_PROCESS_ID
            AND    SML_BOM_KEY   = vRec.SML_BOM_KEY;

-- 2018-03-12 MOD-S by FJ)Agata V1.004
            --ダミーパスが無効な場合のみ、親が同一の選択品番の場合以外は優先順位をリセットする。
            IF (    V_M_ITM_SRCE_ITEM <> vRec.ITM_SRCE_ITEM
                 OR V_M_ITM_SRCE_REV  <> vRec.ITM_SRCE_REV )
               AND  NVL(P_DMY_PASS,' ') <> 'Y' THEN
                V_ALT_CNT := 0;
            END IF;
            V_M_ITM_SRCE_ITEM  := vRec.ITM_SRCE_ITEM;
            V_M_ITM_SRCE_REV   := vRec.ITM_SRCE_REV;
-- 2018-03-12 MOD-E by FJ)Agata V1.004

-- 2018-02-16 MOD-S by FJ)Agata V1.003
            --処理順に優先順位を更新する。
            IF V_ALT_CNT = 0 THEN
                UPDATE S_MLBOM
                -- 2018-03-30 MOD-S by FJ)Agata V1.007
                --SET    ALT = C_ALT_PRI
                SET    ALT = CASE P_ALT_PRI
                             WHEN 'Y' THEN C_ALT_PRI_ZERO
                                      ELSE C_ALT_PRI
                             END
                -- 2018-03-30 MOD-E by FJ)Agata V1.007
                WHERE  PROCESS_ID    = P_PROCESS_ID
                AND    SML_BOM_KEY   = vRec.SML_BOM_KEY;
            ELSE
                UPDATE S_MLBOM
                SET    ALT = LPAD(V_ALT_CNT,2,'0')
                WHERE  PROCESS_ID    = P_PROCESS_ID
                AND    SML_BOM_KEY   = vRec.SML_BOM_KEY;
            END IF;
            V_ALT_CNT := V_ALT_CNT + 1;
-- 2018-02-16 MOD-E by FJ)Agata V1.003

        END IF;

        IF vRec.PP_USER2 = 'Y' THEN
            --同レベルで選択品番が連続している場合以外は選択グループをカウントアップする。
            --IF NOT(V_PP_USER2 = 'Y' AND V_LVL = vRec.LVL_) THEN
            --親が同一の選択品番の場合以外は選択グループをカウントアップする。
            IF NOT(V_ITM_SRCE_ITEM = vRec.ITM_SRCE_ITEM AND V_ITM_SRCE_REV = vRec.ITM_SRCE_REV) THEN
                PR_GET_ALT_COMP_FLG(V_ALT_COMP_FLG, V_ALT_COMP_IDX);
            END IF;

            --親が選択品番の場合は選択グループを1からZに更新する。
            UPDATE S_MLBOM
            SET    SELECTION     = V_ALT_COMP_FLG
            -- 2018-03-30 MOD-S by FJ)Agata V1.007
                 , ALT           = CASE P_ALT_PRI || ALT
                                   WHEN 'Y ' THEN C_ALT_PRI_ZERO
                                             ELSE ALT
                                   END
            -- 2018-03-30 MOD-E by FJ)Agata V1.007
            WHERE  PROCESS_ID    = P_PROCESS_ID
            AND    SML_BOM_KEY   = vRec.SML_BOM_KEY;
        END IF;
        --V_PP_USER2       := vRec.PP_USER2;
        --V_LVL            := vRec.LVL_;
        V_ITM_SRCE_ITEM  := vRec.ITM_SRCE_ITEM;
        V_ITM_SRCE_REV   := vRec.ITM_SRCE_REV;
    END LOOP;

END MAIN;

/*************************************************/
/* 正展開 INSERT                                 */
/* ソート指定：DISP_ORDER                        */
/*************************************************/
PROCEDURE INS_BOM_DISP_ORDER(iP_PROCESS_ID            S_MLBOM.PROCESS_ID%TYPE,
                            iP_ITEM                  BOM.ITEM%TYPE,
                            iP_REVISION              BOM.REVISION%TYPE,
                            iP_BCR_TYPE              BOM.BCR_TYPE%TYPE,
                            iP_EFFDATE               DATE,
                            iP_EFFECTIVEDATE_KBN     VARCHAR2,
                            iP_SUMMARY               VARCHAR2,  -- 2018-02-12 V1.001 ADD by FJ)Shige
                            iP_DMY_PASS              VARCHAR2,
                            iP_ML                    VARCHAR2,
                            iP_STATUS                VARCHAR2,
                            iSML_BOM_KEY             VARCHAR2 DEFAULT NULL,
                            iLVL_                    NUMBER   DEFAULT -1) IS

BEGIN

    --4．子レコードの作成
      --①号口部品表の項目の親、子品目のうち、子品目を検索する条件を設定します。
      --②検索したデータを部品表正展開ワークへ追加

    INSERT INTO S_MLBOM (PROCESS_ID,SML_BOM_KEY,ITEM,REVISION,ALT,BCR_ALT,LVL_,QTY,ITEM_CCN_MAKE,EFFBEG,EFFEND,PHANTOM,PLANNED,MASTSCHED,PRP,ITM_SRCE_ITEM,ITM_SRCE_REV,BOM_USEQ)
    WITH REC(LVL,BOM_DIV,BCR_TYPE,ITEM,REVISION,BCR_ALT,DISP_ORDER,COMP_ITEM,COMP_REV,BALLOON,PHANTOM,ALT_COMP,COMP_QTY,MAKE,EFFBEG,EFFEND,DEVELOPED_FROM,BOM_USEQ)AS(
-- 2018-02-16 MOD by FJ)Agata V1.002
  --SELECT 2
    SELECT 1
          ,' ' AS BOM_DIV
          ,X.BCR_TYPE
          ,X.ITEM
          ,X.REVISION
          ,X.BCR_ALT
          -- 2018-03-30 MOD-S by FJ)Agata V1.008
          --,X.BOM_USEQ AS DISP_ORDER
          -- 2018-04-16 MOD-S by FJ)Agata V1.011
          --LPAD( ROW_NUMBER() OVER (ORDER BY X.BOM_USEQ) ,4,'0') AS DISP_ORDER
          -- 2018-04-16 MOD-S by FJ)Agata V1.012
          --,LPAD( ROW_NUMBER() OVER (ORDER BY NVL(SUBSTR(X.USER_ALPHA2,1,10),' ')) ,4,'0') AS DISP_ORDER
          ,LPAD( ROW_NUMBER() OVER (ORDER BY NVL(SUBSTR(X.USER_ALPHA2,1,10),' '),X.COMP_ITEM,X.COMP_REV) ,4,'0') AS DISP_ORDER
          -- 2018-04-16 MOD-E by FJ)Agata V1.012
          -- 2018-04-16 MOD-E by FJ)Agata V1.011
          -- 2018-03-30 MOD-E by FJ)Agata V1.008
          ,X.COMP_ITEM
          ,X.COMP_REV
          ,X.BALLOON
          ,Z.PHANTOM
          ,X.ALT_COMP
          ,X.COMP_QTY
          ,Z.MAKE
          ,X.EFFBEG
          ,X.EFFEND
          ,NVL(SUBSTR(Z.USER_ALPHA2,18,1) , ' ') AS DEVELOPED_FROM
          ,X.BOM_USEQ
      FROM
           BOM X
          ,ITEM_CCN Y
          ,ITEM_CCN Z
     WHERE X.BCR_TYPE = iP_BCR_TYPE
       AND X.ITEM     = iP_ITEM
       AND X.REVISION = iP_REVISION
       AND Y.ITEM     = X.ITEM
       AND Y.REVISION = X.REVISION
       AND Z.ITEM     = X.COMP_ITEM
       AND Z.REVISION = X.COMP_REV
-- 構成の有効日はBOMでみる
       AND (
             ((NVL(iP_EFFECTIVEDATE_KBN,' ') = '1' AND NVL(X.EFFBEG , TO_DATE('19000101', 'YYYYMMDD')) <= iP_EFFDATE)
               OR
              (NVL(iP_EFFECTIVEDATE_KBN,' ') = '2' AND NVL(X.EFFBEG , TO_DATE('19000101', 'YYYYMMDD')) <= iP_EFFDATE AND NVL(X.EFFEND , TO_DATE('20991231', 'YYYYMMDD')) >= iP_EFFDATE)
               OR
              (NVL(iP_EFFECTIVEDATE_KBN,' ') = '3' AND NVL(X.EFFEND , TO_DATE('20991231', 'YYYYMMDD')) >= iP_EFFDATE))
           )
     UNION ALL
    SELECT CASE WHEN NVL(iP_DMY_PASS,' ') = 'Y' AND ( C.PHANTOM = 'Y' )  THEN A.LVL ELSE A.LVL+1 END
          ,' ' AS BOM_DIV
          ,P.BCR_TYPE
          ,P.ITEM
          ,P.REVISION
          ,P.BCR_ALT
          -- 2018-03-30 MOD-S by FJ)Agata V1.008
          --,P.BOM_USEQ AS DISP_ORDER
          -- 2018-04-16 MOD-S by FJ)Agata V1.011
          --,A.DISP_ORDER || LPAD( ROW_NUMBER() OVER (PARTITION BY A.DISP_ORDER ORDER BY P.BOM_USEQ) ,4,'0') AS DISP_ORDER
          -- 2018-04-16 MOD-S by FJ)Agata V1.012
          --,A.DISP_ORDER || LPAD( ROW_NUMBER() OVER (PARTITION BY A.DISP_ORDER ORDER BY NVL(SUBSTR(P.USER_ALPHA2,1,10) , ' ')) ,4,'0') AS DISP_ORDER
          ,A.DISP_ORDER || LPAD( ROW_NUMBER() OVER (PARTITION BY A.DISP_ORDER ORDER BY NVL(SUBSTR(P.USER_ALPHA2,1,10) , ' '),P.COMP_ITEM,P.COMP_REV) ,4,'0') AS DISP_ORDER
          -- 2018-04-16 MOD-E by FJ)Agata V1.012
          -- 2018-04-16 MOD-E by FJ)Agata V1.011
          -- 2018-03-30 MOD-E by FJ)Agata V1.008
          ,P.COMP_ITEM
          ,P.COMP_REV
          ,P.BALLOON
          ,B.PHANTOM
          ,P.ALT_COMP
-- 2018-02-12 MOD-S by FJ)Shige V1.001
--          ,CASE WHEN NVL(iP_DMY_PASS,' ') = 'Y' AND A.PHANTOM = 'Y' THEN A.COMP_QTY * P.COMP_QTY ELSE P.COMP_QTY END
          ,CASE WHEN NVL(iP_SUMMARY,' ') = 'Y'
           THEN A.COMP_QTY * P.COMP_QTY
           ELSE CASE WHEN NVL(iP_DMY_PASS,' ') = 'Y' AND A.PHANTOM = 'Y'
                THEN A.COMP_QTY * P.COMP_QTY
                ELSE P.COMP_QTY
                END
           END
-- 2018-02-12 MOD-E
          ,B.MAKE
          ,P.EFFBEG
          ,P.EFFEND
          ,NVL(SUBSTR(B.USER_ALPHA2,18,1) , ' ') AS DEVELOPED_FROM
          ,P.BOM_USEQ
      FROM REC A
          ,BOM P
          ,ITEM_CCN B
          ,ITEM B2
          ,ITEM_CCN C
          ,HPL H
     WHERE P.BCR_TYPE = A.BCR_TYPE
       AND P.BCR_ALT  = A.BCR_ALT
       AND P.ITEM     = A.COMP_ITEM
       AND P.REVISION = A.COMP_REV
       AND ((NVL(iP_EFFECTIVEDATE_KBN,' ') = '1' AND NVL(P.EFFBEG , TO_DATE('19000101', 'YYYYMMDD')) <= iP_EFFDATE)
             OR
            (NVL(iP_EFFECTIVEDATE_KBN,' ') = '2' AND NVL(P.EFFBEG , TO_DATE('19000101', 'YYYYMMDD')) <= iP_EFFDATE
             AND NVL(P.EFFEND , TO_DATE('20991231', 'YYYYMMDD')) >= iP_EFFDATE)
             OR
            (NVL(iP_EFFECTIVEDATE_KBN,' ') = '3' AND NVL(P.EFFEND , TO_DATE('20991231', 'YYYYMMDD')) >= iP_EFFDATE)
           )
       AND B.ITEM     = P.COMP_ITEM
       AND B.REVISION = P.COMP_REV
       AND B2.ITEM     = B.ITEM
       AND B2.REVISION = B.REVISION
       AND C.ITEM     = P.ITEM
       AND C.REVISION = P.REVISION
       AND B2.HPL      = H.HPL(+)
-- 2018-02-16 MOD by FJ)Agata V1.002
     --AND ((NVL(iP_ML,' ')='S' AND B.PHANTOM <> 'Y' AND A.LVL < 1)
       AND ((NVL(iP_ML,' ')='S' AND (C.PHANTOM = 'Y' OR A.LVL < 1))
             OR
            (NVL(iP_ML,' ')='M' AND A.LVL < 999)
             OR
            (NVL(iP_ML,' ') NOT IN ('S','M') AND A.LVL = A.LVL)
           )
    )
    SEARCH DEPTH FIRST BY DISP_ORDER SET SORTKEY
    CYCLE COMP_ITEM , COMP_REV SET ISLOOP TO 'Y'DEFAULT 'N'
    SELECT iP_PROCESS_ID
          -- 2018-03-30 MOD-S by FJ)Agata V1.008
          --,iSML_BOM_KEY || LPAD(REC.SORTKEY, 4, 0)
          ,iSML_BOM_KEY || REC.DISP_ORDER
          -- 2018-03-30 MOD-E by FJ)Agata V1.008
          ,REC.COMP_ITEM
          ,REC.COMP_REV
          ,REC.ALT_COMP
          ,REC.BCR_ALT
          ,CASE
             WHEN iLVL_ = -1 THEN
               REC.LVL
             ELSE
               iLVL_ + REC.LVL -1
           END
          ,REC.COMP_QTY
          ,REC.MAKE
          ,REC.EFFBEG
          ,REC.EFFEND
          ,REC.PHANTOM
          ,REC.DEVELOPED_FROM
          ,CASE WHEN LEAD(LVL) OVER(ORDER BY SORTKEY) > LVL THEN 0 ELSE 1 END AS ISLEAF
          ,ISLOOP
          ,REC.ITEM
          ,REC.REVISION
          ,REC.BOM_USEQ
      FROM REC
     WHERE ((NVL(iP_DMY_PASS,' ') = 'Y'
       AND  NOT(REC.PHANTOM = 'Y' AND REC.DEVELOPED_FROM <> 'Y' ))
        OR (NVL(iP_DMY_PASS,' ')  <>  'Y'
       AND REC.PHANTOM            =  REC.PHANTOM
       AND REC.DEVELOPED_FROM     =  REC.DEVELOPED_FROM
            ));

END INS_BOM_DISP_ORDER;

/*************************************************/
/* 正展開 INSERT                                 */
/* ソート指定：構成品目、版数                    */
/*************************************************/
PROCEDURE INS_BOM_ITEMREV(  iP_PROCESS_ID            S_MLBOM.PROCESS_ID%TYPE,
                            iP_ITEM                  BOM.ITEM%TYPE,
                            iP_REVISION              BOM.REVISION%TYPE,
                            iP_BCR_TYPE              BOM.BCR_TYPE%TYPE,
                            iP_EFFDATE               DATE,
                            iP_EFFECTIVEDATE_KBN     VARCHAR2,
                            iP_SUMMARY               VARCHAR2,  -- 2018-02-12 V1.001 ADD by FJ)Shige
                            iP_DMY_PASS              VARCHAR2,
                            iP_ML                    VARCHAR2,
                            iP_STATUS                VARCHAR2,
                            iSML_BOM_KEY             VARCHAR2 DEFAULT NULL,
                            iLVL_                    NUMBER   DEFAULT -1) IS

BEGIN

    --4．子レコードの作成
      --①号口部品表の項目の親、子品目のうち、子品目を検索する条件を設定します。
      --②検索したデータを部品表正展開ワークへ追加

    INSERT INTO S_MLBOM (PROCESS_ID,SML_BOM_KEY,ITEM,REVISION,ALT,BCR_ALT,LVL_,QTY,ITEM_CCN_MAKE,EFFBEG,EFFEND,PHANTOM,PLANNED,MASTSCHED,PRP,ITM_SRCE_ITEM,ITM_SRCE_REV,BOM_USEQ)
    WITH REC(LVL,BOM_DIV,BCR_TYPE,ITEM,REVISION,BCR_ALT,DISP_ORDER,COMP_ITEM,COMP_REV,BALLOON,PHANTOM,ALT_COMP,COMP_QTY,MAKE,EFFBEG,EFFEND,DEVELOPED_FROM,BOM_USEQ)AS(
-- 2018-02-16 MOD by FJ)Agata V1.002
  --SELECT 2
    SELECT 1
          ,' ' AS BOM_DIV
          ,X.BCR_TYPE
          ,X.ITEM
          ,X.REVISION
          ,X.BCR_ALT
          -- 2018-03-30 MOD-S by FJ)Agata V1.008
          --,X.BOM_USEQ AS DISP_ORDER
          ,LPAD( ROW_NUMBER() OVER (ORDER BY X.BOM_USEQ) ,4,'0') AS DISP_ORDER
          -- 2018-03-30 MOD-E by FJ)Agata V1.008
          ,X.COMP_ITEM
          ,X.COMP_REV
          ,X.BALLOON
          ,Z.PHANTOM
          ,X.ALT_COMP
          ,X.COMP_QTY
          ,Z.MAKE
          ,X.EFFBEG
          ,X.EFFEND
          ,NVL(SUBSTR(Z.USER_ALPHA2,18,1) , ' ') AS DEVELOPED_FROM
          ,X.BOM_USEQ
      FROM
           BOM X
          ,ITEM_CCN Y
          ,ITEM_CCN Z
     WHERE X.BCR_TYPE = iP_BCR_TYPE
       AND X.ITEM     = iP_ITEM
       AND X.REVISION = iP_REVISION
       AND Y.ITEM     = X.ITEM
       AND Y.REVISION = X.REVISION
       AND Z.ITEM     = X.COMP_ITEM
       AND Z.REVISION = X.COMP_REV
-- 構成の有効日はBOMでみる
       AND (
             ((NVL(iP_EFFECTIVEDATE_KBN,' ') = '1' AND NVL(X.EFFBEG , TO_DATE('19000101', 'YYYYMMDD')) <= iP_EFFDATE)
               OR
              (NVL(iP_EFFECTIVEDATE_KBN,' ') = '2' AND NVL(X.EFFBEG , TO_DATE('19000101', 'YYYYMMDD')) <= iP_EFFDATE AND NVL(X.EFFEND , TO_DATE('20991231', 'YYYYMMDD')) >= iP_EFFDATE)
               OR
              (NVL(iP_EFFECTIVEDATE_KBN,' ') = '3' AND NVL(X.EFFEND , TO_DATE('20991231', 'YYYYMMDD')) >= iP_EFFDATE))
           )
     UNION ALL
    SELECT CASE WHEN NVL(iP_DMY_PASS,' ') = 'Y' AND ( C.PHANTOM = 'Y' )  THEN A.LVL ELSE A.LVL+1 END
          ,' ' AS BOM_DIV
          ,P.BCR_TYPE
          ,P.ITEM
          ,P.REVISION
          ,P.BCR_ALT
          -- 2018-03-30 MOD-S by FJ)Agata V1.008
          --,P.BOM_USEQ AS DISP_ORDER
          ,A.DISP_ORDER || LPAD( ROW_NUMBER() OVER (PARTITION BY A.DISP_ORDER ORDER BY P.COMP_ITEM,P.COMP_REV) ,4,'0') AS DISP_ORDER
          -- 2018-03-30 MOD-E by FJ)Agata V1.008
          ,P.COMP_ITEM
          ,P.COMP_REV
          ,P.BALLOON
          ,B.PHANTOM
          ,P.ALT_COMP
-- 2018-02-12 MOD-S by FJ)Shige V1.001
--          ,CASE WHEN NVL(iP_DMY_PASS,' ') = 'Y' AND A.PHANTOM = 'Y' THEN A.COMP_QTY * P.COMP_QTY ELSE P.COMP_QTY END
          ,CASE WHEN NVL(iP_SUMMARY,' ') = 'Y'
           THEN A.COMP_QTY * P.COMP_QTY
           ELSE CASE WHEN NVL(iP_DMY_PASS,' ') = 'Y' AND A.PHANTOM = 'Y'
                THEN A.COMP_QTY * P.COMP_QTY
                ELSE P.COMP_QTY
                END
           END
-- 2018-02-12 MOD-E
          ,B.MAKE
          ,P.EFFBEG
          ,P.EFFEND
          ,NVL(SUBSTR(B.USER_ALPHA2,18,1) , ' ') AS DEVELOPED_FROM
          ,P.BOM_USEQ
      FROM REC A
          ,BOM P
          ,ITEM_CCN B
          ,ITEM B2
          ,ITEM_CCN C
          ,HPL H
     WHERE P.BCR_TYPE = A.BCR_TYPE
       AND P.BCR_ALT  = A.BCR_ALT
       AND P.ITEM     = A.COMP_ITEM
       AND P.REVISION = A.COMP_REV
       AND ((NVL(iP_EFFECTIVEDATE_KBN,' ') = '1' AND NVL(P.EFFBEG , TO_DATE('19000101', 'YYYYMMDD')) <= iP_EFFDATE)
             OR
            (NVL(iP_EFFECTIVEDATE_KBN,' ') = '2' AND NVL(P.EFFBEG , TO_DATE('19000101', 'YYYYMMDD')) <= iP_EFFDATE
             AND NVL(P.EFFEND , TO_DATE('20991231', 'YYYYMMDD')) >= iP_EFFDATE)
             OR
            (NVL(iP_EFFECTIVEDATE_KBN,' ') = '3' AND NVL(P.EFFEND , TO_DATE('20991231', 'YYYYMMDD')) >= iP_EFFDATE)
           )
       AND B.ITEM     = P.COMP_ITEM
       AND B.REVISION = P.COMP_REV
       AND B2.ITEM     = B.ITEM
       AND B2.REVISION = B.REVISION
       AND C.ITEM     = P.ITEM
       AND C.REVISION = P.REVISION
       AND B2.HPL      = H.HPL(+)
-- 2018-02-16 MOD by FJ)Agata V1.002
     --AND ((NVL(iP_ML,' ')='S' AND B.PHANTOM <> 'Y' AND A.LVL < 1)
       AND ((NVL(iP_ML,' ')='S' AND (C.PHANTOM = 'Y' OR A.LVL < 1))
             OR
            (NVL(iP_ML,' ')='M' AND A.LVL < 999)
             OR
            (NVL(iP_ML,' ') NOT IN ('S','M') AND A.LVL = A.LVL)
           )
    )
    SEARCH DEPTH FIRST BY COMP_ITEM,COMP_REV SET SORTKEY
    CYCLE COMP_ITEM , COMP_REV SET ISLOOP TO 'Y'DEFAULT 'N'
    SELECT iP_PROCESS_ID
          -- 2018-03-30 MOD-S by FJ)Agata V1.008
          --,iSML_BOM_KEY || LPAD(REC.SORTKEY, 4, 0)
          ,iSML_BOM_KEY || REC.DISP_ORDER
          -- 2018-03-30 MOD-E by FJ)Agata V1.008
          ,REC.COMP_ITEM
          ,REC.COMP_REV
          ,REC.ALT_COMP
          ,REC.BCR_ALT
          ,CASE
             WHEN iLVL_ = -1 THEN
               REC.LVL
             ELSE
               iLVL_ + REC.LVL -1
           END
          ,REC.COMP_QTY
          ,REC.MAKE
          ,REC.EFFBEG
          ,REC.EFFEND
          ,REC.PHANTOM
          ,REC.DEVELOPED_FROM
          ,CASE WHEN LEAD(LVL) OVER(ORDER BY SORTKEY) > LVL THEN 0 ELSE 1 END AS ISLEAF
          ,ISLOOP
          ,REC.ITEM
          ,REC.REVISION
          ,REC.BOM_USEQ
      FROM REC
     WHERE ((NVL(iP_DMY_PASS,' ') = 'Y'
       AND  NOT(REC.PHANTOM = 'Y' AND REC.DEVELOPED_FROM <> 'Y' ))
        OR (NVL(iP_DMY_PASS,' ')  <>  'Y'
       AND REC.PHANTOM            =  REC.PHANTOM
       AND REC.DEVELOPED_FROM     =  REC.DEVELOPED_FROM
            ));

END INS_BOM_ITEMREV;


END C_R2B02Q;
