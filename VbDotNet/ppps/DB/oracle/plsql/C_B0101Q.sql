CREATE OR REPLACE PACKAGE GLOVIA.C_B0101Q
IS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 生産計画取込処理群
  概要   : 生産計画取込時のI/Fテーブル登録処理関連の集合
  名前   : C_B0101Q
  履歴   :
    2009-12-18  CR)Kani  新規作成

     2010/04/21 CR)TAKEUCHI V1.002
       1) モジュール換算値に空白が入っている場合、空白除去して処理を行う
    　  　ようにする。
     2010/04/21 CR)KANI     V1.003
       1) 今回計画数の計算は前回調整数に今回取込数と前回取込数の差分を加算する

     2010/04/28 CR)KANI     V1.004
       1) 内製品以外(ITEM_CCN.MAKE=' ')はエラーとする

     2010/10/01 CR)TAKEUCHI     V1.005
       1) 業務日付が１日の時に実行すると、過去調整ロジックが
       　 正しい動きをしない。

     2015/07/13 FW)ITO      V1.006(peve-01)
       1) レスポンス改善

*******************************************************************************/
    -- CSVレコード
    TYPE csv_type IS RECORD(
                             SrcRecNo        c_v601d.SRC_REC_NO%TYPE
                            ,BudgetGroup     c_v602d.BUDGET_GROUP%TYPE
                            ,Item            c_v601d.ITEM%TYPE
                            ,Revi            c_v601d.REVISION%TYPE
                            ,EquivalenModule Number
                            ,RpSched         c_v601d.RP_SCHED%TYPE
                            ,RpQty1          c_v602d.RP_QTY%TYPE
                            ,RpQty2          c_v602d.RP_QTY%TYPE
                            ,RpQty3          c_v602d.RP_QTY%TYPE
                            ,RpQty4          c_v602d.RP_QTY%TYPE
                            ,RpQty5          c_v602d.RP_QTY%TYPE
                            ,RpQty6          c_v602d.RP_QTY%TYPE
                            ,RpQty7          c_v602d.RP_QTY%TYPE
                            ,RpQty8          c_v602d.RP_QTY%TYPE
                            ,RpQty9          c_v602d.RP_QTY%TYPE
                            ,RpQty10         c_v602d.RP_QTY%TYPE
                            ,RpQty11         c_v602d.RP_QTY%TYPE
                            ,RpQty12         c_v602d.RP_QTY%TYPE
                            ,RpQty13         c_v602d.RP_QTY%TYPE
                            ,RpQty14         c_v602d.RP_QTY%TYPE
                            ,RpQty15         c_v602d.RP_QTY%TYPE
                            ,RpQty16         c_v602d.RP_QTY%TYPE
                            ,RpQty17         c_v602d.RP_QTY%TYPE
                            ,RpQty18         c_v602d.RP_QTY%TYPE
                            ,RpQty19         c_v602d.RP_QTY%TYPE
                            ,RpQty20         c_v602d.RP_QTY%TYPE
                            ,RpQty21         c_v602d.RP_QTY%TYPE
                            ,RpQty22         c_v602d.RP_QTY%TYPE
                            ,RpQty23         c_v602d.RP_QTY%TYPE
                            ,RpQty24         c_v602d.RP_QTY%TYPE
                            ,RpQty25         c_v602d.RP_QTY%TYPE
                            ,RpQty26         c_v602d.RP_QTY%TYPE
                            ,RpQty27         c_v602d.RP_QTY%TYPE
                            ,RpQty28         c_v602d.RP_QTY%TYPE
                            ,RpQty29         c_v602d.RP_QTY%TYPE
                            ,RpQty30         c_v602d.RP_QTY%TYPE
                            ,RpQty31         c_v602d.RP_QTY%TYPE
                            ,RpQtySum        c_v602d.RP_QTY%TYPE
                           );
/*******************************************************************************
  タイプ : プロシジャ
  名前   : 取込生産計画登録
  機能   : 取り込んだ生産計画情報を繰返計画保守テーブルに登録する。
--------------------------------------------------------------------------------
  パラメタ一覧
    名前    : 機能
--------------------------------------------------------------------------------
    p_process_id       : IN  プロセスID
    p_ccn              : IN  CCN
    p_file             : IN  生産計画取込ファイル
*******************************************************************************/
  PROCEDURE pr_set_v601d(
     p_process_id  IN  c_v601d.process_id%TYPE
    ,p_ccn         IN  c_v601d.ccn%TYPE
    ,p_file        IN  CLOB
    ,p_isDelete    IN  VARCHAR
    ,p_businessDate IN  DATE
    ,p_adjustDate  IN  DATE
    ,p_update_dtm       IN c_v601d.UPDATE_DTM%TYPE
    ,p_update_program   IN c_v601d.UPDATE_PROGRAM%TYPE
    ,p_update_id        IN c_v601d.UPDATE_ID%TYPE);

END C_B0101Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_B0101Q
IS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 生産計画取込処理群
  概要   : 生産計画取込時のI/Fテーブル登録処理関連の集合
  名前   : C_B0101Q
  履歴   :
    2009-12-18  CR)Kani  新規作成
    2010-03-09  CR)Kani  1.5次対応
    2015-07-13  FW)Ito   peve-001:レスポンス改善
*******************************************************************************/

/*******************************************************************************
  タイプ : プロシジャ
  名前   : 取込生産計画登録
  機能   : 取り込んだ生産計画情報を繰返計画保守テーブルに登録する。
--------------------------------------------------------------------------------
  パラメタ一覧
    名前    : 機能
--------------------------------------------------------------------------------
    p_process_id       : IN  プロセスID
    p_ccn              : IN  CCN
    p_file             : IN  生産計画取込ファイル
    p_isDelete         : IN  削除データ作成フラグ（1.0次のみ使用)
    p_update_dtm       : IN
    p_update_program   : IN
    p_update_id        : IN
*******************************************************************************/
  PROCEDURE pr_set_v601d(
     p_process_id  IN  c_v601d.process_id%TYPE
    ,p_ccn         IN  c_v601d.ccn%TYPE
    ,p_file        IN  CLOB
    ,p_isDelete    IN  VARCHAR
    ,p_businessDate  IN  DATE
    ,p_adjustDate  IN  DATE
    ,p_update_dtm       IN c_v601d.UPDATE_DTM%TYPE
    ,p_update_program   IN c_v601d.UPDATE_PROGRAM%TYPE
    ,p_update_id        IN c_v601d.UPDATE_ID%TYPE)

  IS

    -- 定数定義
    c_loc_type                LOC.TYPE_%TYPE := 'WC';
    c_rtng_used               c_v601d.RTNG_USED%TYPE := 'N';  -- 工順使用
    c_bom_used                c_v601d.BOM_USED%TYPE := 'I';   -- 部品表使用
    c_auto_create             c_v601d.AUTO_CREATE%TYPE := 'N';-- 自動生成フラグ

    c_gpm_CreateRpBom_MasLoc  C_X107D.MAS_LOC %TYPE :='ALL';            -- 汎用マスタ検索キー
    c_gpm_CreateRpBom_key1    C_X107D.CODE_KEY1%TYPE :='CREATE_RP_BOM'; -- 汎用マスタ検索キー

    c_rp_completion           RP_SCHED.RP_RC_CODE%TYPE := 'C'; -- 完了

    c_msgid_W0356             C_X108D.MESSAGE_CD%TYPE := 'W0356'; -- 内作品以外指定エラー

    -- 変数定義
    TYPE v601d_type IS TABLE OF C_V601D%ROWTYPE;
    TYPE v602d_type IS TABLE OF C_V602D%ROWTYPE;
    TYPE vMaxBudgetSeq_type IS TABLE OF C_B201D%ROWTYPE INDEX BY BINARY_INTEGER;

    vCsvRecord                csv_type;
    vAdjustCsvRecord          csv_type;
    v601dT                    v601d_type;
    v601dR                    c_v601d%ROWTYPE;
    v602dT                    v602d_type;
    v602dR                    c_v602d%ROWTYPE;
    vMaxBudgetSeq             vMaxBudgetSeq_type;
    v201dR                    C_B201d%ROWTYPE;

    vPos                      PLS_INTEGER := 0;
    vPosOld                   PLS_INTEGER := 1;
    vRecord                   VARCHAR(1000) := '';
    vFile                     CLOB;
    vDrecord                  VARCHAR(1000) := '';

    vMasLoc                   c_v601d.MAS_LOC%TYPE;
    vRpSched                  c_v601d.RP_SCHED%TYPE;
    vRpDay                    PLS_INTEGER := 0;
    vProcMode                 c_v601d.PROC_MODE%TYPE;
    vResCode                  c_v601d.RES_CODE%TYPE;
    vDayInMonth               PLS_INTEGER := 0;
    vRowCount                 PLS_INTEGER := 0;

    vDate                     DATE;
    -----------------------------------
    -- カーソル
    -----------------------------------
    -- 最大スケジュール連番取得
    CURSOR cur_get_MaxSchedule(
            p_RpYm            C_B201D.RP_YM%TYPE)
    IS
      SELECT
             MAX(A.RP_SCHED) AS RP_SCHED
        FROM
             C_B201D A
      WHERE
            A.RP_YM         = p_RpYm
    ;
    -- スケジュール取得
    CURSOR cur_get_Schedule(
             p_Item            C_B201D.ITEM%TYPE
            ,p_Revi            C_B201D.REVISION%TYPE
            ,p_Ccn             C_B201D.CCN%TYPE
            ,p_BudgetGroup     C_B201D.BUDGET_GROUP%TYPE
            ,p_RpYm            C_B201D.RP_YM%TYPE )
    IS
      SELECT
             MAX(A.RP_SCHED)    AS RP_SCHED
        FROM
             C_B201D A
       WHERE
             A.ITEM          = p_Item
         AND A.REVISION      = p_Revi
         AND A.CCN           = p_Ccn
         AND A.BUDGET_GROUP  = p_BudgetGroup
         AND A.RP_YM         = p_RpYm
    ;
    -- 自動生成フラグ設定値取得
    CURSOR cur_get_CreateRpBomValue(
             p_ccn             C_X107D.CCN %TYPE )
    IS
      SELECT
             GPM.CHARACTERS_SHORT1    AS CreateRpBom --自動生成フラグ設定値
        FROM
             C_X107D GPM  -- Generic Parameter master
       WHERE
             GPM.CCN       = p_ccn
         AND GPM.MAS_LOC   = c_gpm_CreateRpBom_MasLoc
         AND GPM.CODE_KEY1 = c_gpm_CreateRpBom_key1
    ;

-- ADD >>
    -- 1.0次専用
    -- 削除スケジュール取得
    CURSOR cur_get_DeleteRpSched(
             p_Ccn              C_B201D.CCN%TYPE
            ,p_Item             C_B201D.ITEM%TYPE
            ,p_Revi             C_B201D.REVISION%TYPE
            ,p_BudgetGroup      C_B201D.BUDGET_GROUP%TYPE)
    IS
      SELECT
             PSHH.RP_SCHED AS RP_SCHED  -- スケジュール値
            ,PSHH.MAS_LOC AS MAS_LOC  -- マスタロケーション
        FROM
             C_B201D PSHH -- Production Schedule change History Header
       WHERE
             PSHH.CCN          = p_Ccn
         AND PSHH.ITEM         = p_Item
         AND PSHH.REVISION     = p_Revi
         AND PSHH.BUDGET_GROUP = p_BudgetGroup
         AND EXISTS(SELECT 'X'
                      FROM RP_SCHED  RP -- Repetitive Schedule File
                     WHERE RP.CCN = PSHH.CCN
                       AND RP.MAS_LOC = PSHH.MAS_LOC
                       AND RP.ITEM = PSHH.ITEM
                       AND RP.REVISION = PSHH.REVISION
                       AND RP.RP_SCHED = PSHH.RP_SCHED
                   )
     ;

     CURSOR cur_isDeleteItemExists(
             p_process_id       C_V601D.PROCESS_ID%TYPE
            ,p_Ccn              C_V601D.CCN%TYPE
            ,p_Item             C_V601D.ITEM%TYPE
            ,p_Revi             C_V601D.REVISION%TYPE
            ,p_RpSched          C_V601D.RP_SCHED%TYPE)
     IS
       SELECT
              RMIF.RP_SCHED AS RP_SCHED  -- スケジュール値
         FROM
              C_V601D RMIF
        WHERE
              RMIF.PROCESS_ID = p_process_id
          AND RMIF.CCN        = p_Ccn
          AND RMIF.ITEM       = p_Item
          AND RMIF.REVISION   = p_Revi
          AND RMIF.RP_SCHED   = p_RpSched
     ;

-- ADD <<
-- @2010/03/09 ADD 1.5次 >>
    -- 過去日計画数合計取得
    CURSOR cur_Get_QtySum(
             p_Ccn              C_B201D.CCN%TYPE
            ,p_Item             C_B201D.ITEM%TYPE
            ,p_Revi             C_B201D.REVISION%TYPE
            ,p_BudgetGroup      C_B201D.BUDGET_GROUP%TYPE
            ,p_BusinessDate     Date
            ,p_AdjustDate       Date)
    IS
      SELECT
             -----------------------------------------------2010/10/01 DEL-START V1.005
             --SUM(PSHD.CUR_IMPORT_QTY) AS CUR_QTY_SUM
             -----------------------------------------------2010/10/01 DEL-END   V1.005
             -----------------------------------------------2010/10/01 ADD-START V1.005
             NVL(SUM(PSHD.CUR_IMPORT_QTY),0) AS CUR_QTY_SUM
             -----------------------------------------------2010/10/01 ADD-END   V1.005
        FROM
             C_B201D PSHH -- Production Schedule change History Header
               INNER JOIN C_B202D PSHD --     Production Schedule change History Details
             -----------------------------------------------2015/07/13 DEL-START V1.006(peve-001)
             --  ON PSHD.CCN = PSHD.CCN
             -----------------------------------------------2015/07/13 DEL-END   V1.006(peve-001)
             -----------------------------------------------2015/07/13 ADD-START V1.006(peve-001)
                 ON PSHD.CCN = PSHH.CCN
             -----------------------------------------------2015/07/13 ADD-END   V1.006(peve-001)
                AND PSHD.ITEM = PSHH.ITEM
                AND PSHD.REVISION = PSHH.REVISION
                AND PSHD.BUDGET_GROUP = PSHH.BUDGET_GROUP
                AND PSHD.RP_YM = PSHH.RP_YM
                AND PSHD.RP_DATE BETWEEN TRUNC(p_AdjustDate,'MONTH') AND p_BusinessDate -1 -- 月初から業務日付の前日まで
       WHERE
             PSHH.CCN = p_Ccn
         AND PSHH.ITEM = p_Item
         AND PSHH.REVISION = p_Revi
         AND PSHH.BUDGET_GROUP = p_BudgetGroup
         AND PSHH.RP_YM = TO_CHAR(p_AdjustDate,'yyyymm')
       ;
    -- 過去日計画数取得
    CURSOR cur_Get_PreQty(
             p_Ccn              C_B201D.CCN%TYPE
            ,p_Item             C_B201D.ITEM%TYPE
            ,p_Revi             C_B201D.REVISION%TYPE
            ,p_BudgetGroup      C_B201D.BUDGET_GROUP%TYPE
            ,p_RpDate           Date)
    IS
      SELECT
             PSHD.CUR_QTY  AS QTY
            ,PSHD.CUR_IMPORT_QTY AS IMPORT_QTY
        FROM
             C_B201D PSHH -- Production Schedule change History Header
               INNER JOIN C_B202D PSHD --     Production Schedule change History Details
             -----------------------------------------------2015/07/13 DEL-START V1.006(peve-001)
             --  ON PSHD.CCN = PSHD.CCN
             -----------------------------------------------2015/07/13 DEL-END   V1.006(peve-001)
             -----------------------------------------------2015/07/13 ADD-START V1.006(peve-001)
                 ON PSHD.CCN = PSHH.CCN
             -----------------------------------------------2015/07/13 ADD-END   V1.006(peve-001)
                AND PSHD.ITEM = PSHH.ITEM
                AND PSHD.REVISION = PSHH.REVISION
                AND PSHD.BUDGET_GROUP = PSHH.BUDGET_GROUP
                AND PSHD.RP_YM = PSHH.RP_YM
                AND PSHD.RP_DATE = p_RpDate
       WHERE
             PSHH.CCN = p_Ccn
         AND PSHH.ITEM = p_Item
         AND PSHH.REVISION = p_Revi
         AND PSHH.BUDGET_GROUP = p_BudgetGroup
         AND PSHH.RP_YM = TO_CHAR(p_RpDate,'yyyymm')
       ;

    -- 実績計上判定
    CURSOR cur_Check_Complecation(
             p_Ccn              RP_SCHED.CCN%TYPE
            ,p_MasLoc           RP_SCHED.MAS_LOC%TYPE
            ,p_Item             RP_SCHED.ITEM%TYPE
            ,p_Revi             RP_SCHED.REVISION%TYPE
            ,p_RpSched          RP_SCHED.RP_SCHED%TYPE
            ,p_RpDate           RP_SCHED.RP_DATE %TYPE)
    IS
      SELECT
              RPS.RP_RC_CODE    AS RP_RC_CODE
        FROM
              RP_SCHED  RPS     -- Repetitive Schedule File
       WHERE
             RPS.CCN = p_Ccn               -- 会社コード
         AND RPS.MAS_LOC = p_MasLoc     -- マスタLOC
         AND RPS.ITEM = p_Item             -- 品番
         AND RPS.REVISION = p_Revi         -- 版数
         AND RPS.RP_SCHED = p_RpSched      -- スケジュール
         AND RPS.RP_DATE = p_RpDate        -- 要求日
         AND RPS.RP_RC_CODE = c_rp_completion  -- Requirement/Completion Code
       ;

   -- マスタLOC取得
   CURSOR cur_getMasLoc(
            p_ccn              C_X113D.CCN%TYPE
           ,p_Budgetgroup      C_X113D.BUDGET_GROUP%TYPE)
   IS
       SELECT
              BGM.MAS_LOC AS MAS_LOC
         FROM
              C_X113D BGM -- Budget group master
        WHERE
              BGM.CCN = p_ccn
          AND BGM.BUDGET_GROUP = p_Budgetgroup
   ;

   -- ITEM情報取得
   CURSOR cur_getItemInfo(
            p_Ccn            ITEM_CCN.CCN%TYPE
           ,p_Item           ITEM_CCN.ITEM %TYPE
           ,p_Revision       ITEM_CCN.REVISION %TYPE
   )
   IS
       SELECT
              ITC.MAKE AS MAKE   -- MAKE
         FROM
              ITEM_CCN  ITC      -- ITEM_CCN
        WHERE
              ITC.CCN = p_ccn            -- CCN
          AND ITC.ITEM = p_item          -- ITEM
          AND ITC.REVISION = p_revision  -- REVISION
   ;
-- @2010/03/09 ADD 1.5次 <<

    -----------------------------------
    -- サブプログラム
    -----------------------------------
    /*******************************************************************************
      タイプ : ファンクション
      名前   : エラーチェック
      機能   : 入力されたレコードについてチェックを行いエラーコードを返す
    --------------------------------------------------------------------------------
      パラメタ一覧
        名前    : 機能
    --------------------------------------------------------------------------------
        p_csv              :  IN  CSVレコード
        戻り値             :  正常：空文字　エラー：エラーコード
    *******************************************************************************/
    FUNCTION fn_isError(
               p_csv         IN csv_type ) RETURN C_V601D.RES_CODE%TYPE
    IS
      vResCode                C_V601D.RES_CODE%TYPE;
    BEGIN
      vResCode := '';
      FOR rec IN cur_getItemInfo(
                                  p_Ccn => p_Ccn
                                 ,p_Item => p_csv.Item
                                 ,p_Revision => p_csv.Revi
                                )
      LOOP
          IF rec.MAKE = ' ' THEN
            -- 内作品以外を指定した場合はエラーとする
            vResCode := c_msgid_W0356;
          END IF;

      END LOOP;

      RETURN vResCode;
    END;

-- @2010/03/09 ADD 1.5次 >>
    /*******************************************************************************
      タイプ : ファンクション
      名前   : 計画数設定
      機能   : 指定された日の計画数を変更したレコードを返す
    --------------------------------------------------------------------------------
      パラメタ一覧
        名前    : 機能
    --------------------------------------------------------------------------------
        p_csv              :  IN  CSVレコード
        p_day              :  IN  計画日
        p_qty              :  IN  計画数
        戻り値             :  計画数変更後のCSVレコード
    *******************************************************************************/
    FUNCTION fn_setQty(
               p_csv         IN csv_type
              ,p_day         IN date
              ,p_qty         IN NUMBER ) RETURN csv_type
    IS
      vCsvRecord                    csv_type;
    BEGIN
      vCsvRecord := p_csv;
      CASE EXTRACT(DAY FROM p_day)
        WHEN 1  THEN  vCsvRecord.RpQty1  := p_qty;
        WHEN 2  THEN  vCsvRecord.RpQty2  := p_qty;
        WHEN 3  THEN  vCsvRecord.RpQty3  := p_qty;
        WHEN 4  THEN  vCsvRecord.RpQty4  := p_qty;
        WHEN 5  THEN  vCsvRecord.RpQty5  := p_qty;
        WHEN 6  THEN  vCsvRecord.RpQty6  := p_qty;
        WHEN 7  THEN  vCsvRecord.RpQty7  := p_qty;
        WHEN 8  THEN  vCsvRecord.RpQty8  := p_qty;
        WHEN 9  THEN  vCsvRecord.RpQty9  := p_qty;
        WHEN 10 THEN  vCsvRecord.RpQty10 := p_qty;
        WHEN 11 THEN  vCsvRecord.RpQty11 := p_qty;
        WHEN 12 THEN  vCsvRecord.RpQty12 := p_qty;
        WHEN 13 THEN  vCsvRecord.RpQty13 := p_qty;
        WHEN 14 THEN  vCsvRecord.RpQty14 := p_qty;
        WHEN 15 THEN  vCsvRecord.RpQty15 := p_qty;
        WHEN 16 THEN  vCsvRecord.RpQty16 := p_qty;
        WHEN 17 THEN  vCsvRecord.RpQty17 := p_qty;
        WHEN 18 THEN  vCsvRecord.RpQty18 := p_qty;
        WHEN 19 THEN  vCsvRecord.RpQty19 := p_qty;
        WHEN 20 THEN  vCsvRecord.RpQty20 := p_qty;
        WHEN 21 THEN  vCsvRecord.RpQty21 := p_qty;
        WHEN 22 THEN  vCsvRecord.RpQty22 := p_qty;
        WHEN 23 THEN  vCsvRecord.RpQty23 := p_qty;
        WHEN 24 THEN  vCsvRecord.RpQty24 := p_qty;
        WHEN 25 THEN  vCsvRecord.RpQty25 := p_qty;
        WHEN 26 THEN  vCsvRecord.RpQty26 := p_qty;
        WHEN 27 THEN  vCsvRecord.RpQty27 := p_qty;
        WHEN 28 THEN  vCsvRecord.RpQty28 := p_qty;
        WHEN 29 THEN  vCsvRecord.RpQty29 := p_qty;
        WHEN 30 THEN  vCsvRecord.RpQty30 := p_qty;
        WHEN 31 THEN  vCsvRecord.RpQty31 := p_qty;
        ELSE NULL;
      END CASE;
      RETURN vCsvRecord;
    END;

    /*******************************************************************************
      タイプ : ファンクション
      名前   : 計画数取得
      機能   : 指定された日の計画数を取得する
    --------------------------------------------------------------------------------
      パラメタ一覧
        名前    : 機能
    --------------------------------------------------------------------------------
        p_csv              :  IN  CSVレコード
        p_day              :  IN  計画日
        戻り値             :  計画数
    *******************************************************************************/
    FUNCTION fn_getQty(
               p_csv         IN csv_type
              ,p_day         IN date ) RETURN NUMBER
    IS
      vqty                   NUMBER;
    BEGIN
      vqty := 0;
      CASE EXTRACT(DAY FROM p_day)
        WHEN 1  THEN  vqty := p_csv.RpQty1 ;
        WHEN 2  THEN  vqty := p_csv.RpQty2 ;
        WHEN 3  THEN  vqty := p_csv.RpQty3 ;
        WHEN 4  THEN  vqty := p_csv.RpQty4 ;
        WHEN 5  THEN  vqty := p_csv.RpQty5 ;
        WHEN 6  THEN  vqty := p_csv.RpQty6 ;
        WHEN 7  THEN  vqty := p_csv.RpQty7 ;
        WHEN 8  THEN  vqty := p_csv.RpQty8 ;
        WHEN 9  THEN  vqty := p_csv.RpQty9 ;
        WHEN 10 THEN  vqty := p_csv.RpQty10;
        WHEN 11 THEN  vqty := p_csv.RpQty11;
        WHEN 12 THEN  vqty := p_csv.RpQty12;
        WHEN 13 THEN  vqty := p_csv.RpQty13;
        WHEN 14 THEN  vqty := p_csv.RpQty14;
        WHEN 15 THEN  vqty := p_csv.RpQty15;
        WHEN 16 THEN  vqty := p_csv.RpQty16;
        WHEN 17 THEN  vqty := p_csv.RpQty17;
        WHEN 18 THEN  vqty := p_csv.RpQty18;
        WHEN 19 THEN  vqty := p_csv.RpQty19;
        WHEN 20 THEN  vqty := p_csv.RpQty20;
        WHEN 21 THEN  vqty := p_csv.RpQty21;
        WHEN 22 THEN  vqty := p_csv.RpQty22;
        WHEN 23 THEN  vqty := p_csv.RpQty23;
        WHEN 24 THEN  vqty := p_csv.RpQty24;
        WHEN 25 THEN  vqty := p_csv.RpQty25;
        WHEN 26 THEN  vqty := p_csv.RpQty26;
        WHEN 27 THEN  vqty := p_csv.RpQty27;
        WHEN 28 THEN  vqty := p_csv.RpQty28;
        WHEN 29 THEN  vqty := p_csv.RpQty29;
        WHEN 30 THEN  vqty := p_csv.RpQty30;
        WHEN 31 THEN  vqty := p_csv.RpQty31;
        ELSE NULL;
      END CASE;
      RETURN vqty;
    END;
    /*******************************************************************************
      タイプ : ファンクション
      名前   : 差分調整
      機能   : 過去日の変更計画数量を調整日に反映する
    --------------------------------------------------------------------------------
      パラメタ一覧
        名前    : 機能
    --------------------------------------------------------------------------------
        p_csv              :  IN  CSVレコード
        p_businessDate     :  IN  業務日付
        p_adjustDate       :  IN  調整日
        戻り値             :  計画数変更後のCSVレコード
    *******************************************************************************/
    FUNCTION fn_adjustQty(
               p_csv                IN csv_type
              ,p_businessDate       IN date
              ,p_adjustDate         IN date ) RETURN csv_type
    IS
      vCurQtySum                    NUMBER;
      vPreQtySum                    NUMBER;
      vAdjustQty                    NUMBER;
      vDecreaseQty                  NUMBER;
      vQty                          NUMBER;
      vDay                          NUMBER;
      vDate                         DATE;
      vDayInMonth                   NUMBER;
      vCsvRecord                    csv_type;
    BEGIN
        vCsvRecord := p_csv;
        -- 差分調整処理
        vPreQtySum := 0;
        vCurQtySum := 0;
        -- 調整日が含まれる月の月初から調整日前日までの前回取り込んだ計画数を取得する
        For rec in cur_Get_QtySum(
                                   p_Ccn => p_Ccn
                                  ,p_Item => vCsvRecord.Item
                                  ,p_Revi => vCsvRecord.Revi
                                  ,p_BudgetGroup => vCsvRecord.BudgetGroup
                                  ,p_businessDate => p_businessDate
                                  ,p_AdjustDate => p_adjustDate
                                 )
        LOOP
          IF rec.CUR_QTY_SUM >= 0 THEN
            vPreQtySum := rec.CUR_QTY_SUM;
          END IF;
        END LOOP;

        -----------------------------------------------2010/10/01 ADDL-START V1.005
        IF EXTRACT(DAY FROM p_businessDate) != 1 THEN
        -----------------------------------------------2010/10/01 ADD-END    V1.005

          -- 調整日が含まれる月の月初から業務日付前日までの今回取り込んだ計画数を取得する
          vDate := TRUNC(p_adjustDate,'MONTH');
          FOR vDay IN 1..EXTRACT(DAY FROM p_businessDate -1) LOOP
            -- 計画数の取得
            vQty := fn_getQty(vCsvRecord,vDate);
            vCurQtySum := vCurQtySum + vQty;
            vDate := vDate + 1;
          END LOOP;

         --　調整期間の計画数は前回取り込んだ計画数を設定する
         vDate := TRUNC(p_adjustDate,'MONTH');
         FOR vDay IN 1..EXTRACT(DAY FROM p_businessDate -1) LOOP
           vQty := 0;
           For rec in cur_Get_PreQty(
                                     p_Ccn => p_Ccn
                                    ,p_Item => vCsvRecord.Item
                                    ,p_Revi => vCsvRecord.Revi
                                    ,p_BudgetGroup => vCsvRecord.BudgetGroup
                                    ,p_RpDate => vDate
                                   )
           LOOP
             IF rec.Qty >= 0 THEN
               vQty := rec.Qty;
             END IF;
           END LOOP;
           vCsvRecord := fn_setQty(vCsvRecord,vDate,vQty);
           vDate := vDate + 1;
          END LOOP;

        -----------------------------------------------2010/10/01 ADD-START V1.005
        END IF;
        -----------------------------------------------2010/10/01 ADD-END   V1.005

        -- 今回取込数は前回調整数に今回取込数と前回取込数の差分を加算する
        vDate := p_businessDate;
        FOR vDay IN EXTRACT(DAY FROM p_businessDate ).. EXTRACT(DAY FROM LAST_DAY(p_adjustDate)) LOOP
          vQty := fn_getQty(vCsvRecord,vDate);
          For rec in cur_Get_PreQty(
                                    p_Ccn => p_Ccn
                                   ,p_Item => vCsvRecord.Item
                                   ,p_Revi => vCsvRecord.Revi
                                   ,p_BudgetGroup => vCsvRecord.BudgetGroup
                                   ,p_RpDate => vDate
                                   )
          LOOP
            vQty := rec.Qty + (fn_getQty(vCsvRecord,vDate) - rec.IMPORT_QTY);
            IF vQty < 0 THEN
               -- 計画数が0未満になる場合は0にする
               vQty:= 0;
            END IF;
          END LOOP;
          vCsvRecord := fn_setQty(vCsvRecord,vDate,vQty);
          vDate := vDate + 1;
        END LOOP;

        -- 今回分と前回分で差分がない場合は処理終了
        IF vCurQtySum = vPreQtySum THEN
          Return vCsvRecord;
        END IF;

        -- 差分を調整日に反映する
        IF vCurQtySum > vPreQtySum THEN
          -- 今回分 > 前回分 => 加算調整
          vAdjustQty := fn_getQty(vCsvRecord,p_adjustDate) + (vCurQtySum - vPreQtySum);
          vCsvRecord := fn_setQty(vCsvRecord,p_adjustDate,vAdjustQty);
        ELSE
          -- 今回分 < 前回分 => 減算調整
         vDate := p_adjustDate;
         vDecreaseQty := vPreQtySum - vCurQtySum ;
         FOR vDay IN EXTRACT(DAY FROM p_adjustDate ).. EXTRACT(DAY FROM LAST_DAY(p_adjustDate)) LOOP
           vQty := fn_getQty(vCsvRecord,vDate);
           IF vQty - vDecreaseQty >= 0 THEN
             vCsvRecord := fn_setQty(vCsvRecord,vDate,vQty - vDecreaseQty);
             EXIT;
           ELSE
             vCsvRecord := fn_setQty(vCsvRecord,vDate,0);
             vDecreaseQty := vDecreaseQty - vQty;
           END IF;
           vDate := vDate + 1;
          END LOOP;
        END IF;

        RETURN vCsvRecord;

    END;

     /*******************************************************************************
      タイプ : プロシジャ
      名前   : [生産計画変更履歴ヘッダーワーク] レコード作成
      機能   : 生産計画情報から[生産計画変更履歴ヘッダーワーク] レコードを作成する
    --------------------------------------------------------------------------------
      パラメタ一覧
        名前    : 機能
    --------------------------------------------------------------------------------
        p_process_id       : IN  プロセスID
        p_ccn              : IN  CCN
        p_csv              : IN  生産計画レコード
        p_rpsched          : IN  スケジュール
        p_rpdate           : IN  マスタLOC
    *******************************************************************************/
      PROCEDURE pr_insert_b301d(
                  p_process_id         IN C_B301D.PROCESS_ID %TYPE
                 ,p_ccn                IN C_B301D.CCN %TYPE
                 ,p_item               IN C_B301D.ITEM%TYPE
                 ,p_revision           IN C_B301D.REVISION%TYPE
                 ,p_budget_group       IN C_B301D.BUDGET_GROUP%TYPE
                 ,p_rp_ym              IN C_B301D.RP_YM%TYPE
                 ,p_rp_sched           IN C_B301D.RP_SCHED%TYPE
                 ,p_cur_import_date    IN C_B301D.CUR_IMPORT_DATE%TYPE
                 ,p_mas_loc            IN C_B301D.MAS_LOC%TYPE
                 ,p_update_dtm         IN C_B301D.UPDATE_DTM %TYPE
                 ,p_update_program     IN C_B301D.UPDATE_PROGRAM %TYPE
                 ,p_update_id          IN C_B301D.UPDATE_ID%TYPE)
      IS

      BEGIN
        INSERT INTO C_B301D                                /* 生産計画変更履歴ヘッダワーク */
          (
             PROCESS_ID                                    /* プロセスID           */
            ,CCN                                           /* 会社コード           */
            ,ITEM                                          /* 品目                 */
            ,REVISION                                      /* 版数                 */
            ,BUDGET_GROUP                                  /* 予算単位             */
            ,RP_YM                                         /* 年月                 */
            ,RP_SCHED                                      /* スケジュール         */
            ,MAS_LOC                                       /* マスターロケーション */
            ,CUR_IMPORT_DATE                               /* 今回取込日付         */
            ,INSERT_DTM
            ,INSERT_PROGRAM
            ,INSERT_ID
            ,UPDATE_DTM
            ,UPDATE_PROGRAM
            ,UPDATE_ID
          )
          VALUES(
            p_process_id                                    /* プロセスID           */
           ,p_ccn                                           /* 会社コード           */
           ,p_item                                          /* 品目                 */
           ,p_revision                                      /* 版数                 */
           ,p_budget_group                                  /* 予算単位             */
           ,p_rp_ym                                         /* 年月                 */
           ,p_rp_sched                                      /* スケジュール         */
           ,p_mas_loc                                       /* マスターロケーション */
           ,p_cur_import_date                               /* 今回取込日付         */
           ,p_update_dtm
           ,p_update_program
           ,p_update_id
           ,p_update_dtm
           ,p_update_program
           ,p_update_id
          );
      END ;

    /*******************************************************************************
      タイプ : プロシジャ
      名前   : [生産計画変更履歴明細ワーク] レコード作成
      機能   : 生産計画情報から[生産計画変更履歴明細ワーク] レコードを作成する
    --------------------------------------------------------------------------------
      パラメタ一覧
        名前    : 機能
    --------------------------------------------------------------------------------
        p_process_id       : IN  プロセスID
        p_ccn              : IN  会社コード
        p_item             : IN  品目
        p_revision         : IN  版数
        p_budget_group     : IN  予算単位
        p_rp_ym            : IN  年月
        p_rp_date          : IN  要求日
        p_cur_qty          : IN  今回計画数
        p_cur_import_qty   : IN  今回取込計画数
        p_cur_adjust_qty   : IN  今回調整計画数
    *******************************************************************************/
      PROCEDURE pr_insert_b302d(
                  p_process_id         IN C_B302D.PROCESS_ID %TYPE       /* プロセスID     */
                 ,p_ccn                IN C_B302D.CCN %TYPE              /* 会社コード     */
                 ,p_item               IN C_B302D.ITEM%TYPE              /* 品目           */
                 ,p_revision           IN C_B302D.REVISION%TYPE          /* 版数           */
                 ,p_budget_group       IN C_B302D.BUDGET_GROUP%TYPE      /* 予算単位       */
                 ,p_rp_ym              IN C_B302D.RP_YM%TYPE             /* 年月           */
                 ,p_rp_date            IN C_B302D.RP_DATE%TYPE           /* 要求日         */
                 ,p_cur_qty            IN C_B302D.CUR_QTY%TYPE           /* 今回計画数     */
                 ,p_cur_import_qty     IN C_B302D.CUR_IMPORT_QTY%TYPE    /* 今回取込計画数 */
                 ,p_cur_adjust_qty     IN C_B302D.CUR_ADJUST_QTY%TYPE    /* 今回調整計画数 */
                 ,p_update_dtm         IN C_B301D.UPDATE_DTM %TYPE
                 ,p_update_program     IN C_B301D.UPDATE_PROGRAM %TYPE
                 ,p_update_id          IN C_B301D.UPDATE_ID%TYPE)
      IS

      BEGIN
        INSERT INTO C_B302D                                /* 生産計画変更履歴明細ワーク */
          (
             PROCESS_ID                                    /* プロセスID           */
            ,CCN                                           /* 会社コード           */
            ,ITEM                                          /* 品目                 */
            ,REVISION                                      /* 版数                 */
            ,BUDGET_GROUP                                  /* 予算単位             */
            ,RP_YM                                         /* 年月                 */
            ,RP_DATE        　　　　　　　　　　　　　　　 /* 要求日               */
            ,CUR_QTY                                       /* 今回計画数           */
            ,CUR_IMPORT_QTY                                /* 今回取込計画数       */
            ,CUR_ADJUST_QTY                                /* 今回調整計画数       */
            ,INSERT_DTM
            ,INSERT_PROGRAM
            ,INSERT_ID
            ,UPDATE_DTM
            ,UPDATE_PROGRAM
            ,UPDATE_ID
          )
          VALUES(
             p_process_id                                  /*  プロセスID     */
            ,p_ccn                                         /*  会社コード     */
            ,p_item                                        /*  品目           */
            ,p_revision                                    /*  版数           */
            ,p_budget_group                                /*  予算単位       */
            ,p_rp_ym                                       /*  年月           */
            ,p_rp_date                                     /*  要求日         */
            ,p_cur_qty                                     /*  今回計画数     */
            ,p_cur_import_qty                              /*  今回取込計画数 */
            ,p_cur_adjust_qty                              /*  今回調整計画数 */
            ,p_update_dtm
            ,p_update_program
            ,p_update_id
            ,p_update_dtm
            ,p_update_program
            ,p_update_id
          );
      END ;

-- @2010/03/09 ADD 1.5次 <<
    /*******************************************************************************
      タイプ : プロシジャ
      名前   : 年月変換
      機能   : 年月(YYYYMM)を年(2桁)+月(1桁)に変換する
    --------------------------------------------------------------------------------
      パラメタ一覧
        名前    : 機能
    --------------------------------------------------------------------------------
        p_csv              :  IN  CSVレコード
        p_tbl              : OUT  項目テーブル
    *******************************************************************************/
      FUNCTION  fn_yyyymmToyya(
                  p_ym                IN VARCHAR ) RETURN VARCHAR

      IS
        vReturn                    VARCHAR2(3) := '';
        vYY                        VARCHAR2(2) := '';
        vMM                        VARCHAR2(1) := '';
      BEGIN
        -- 年下2桁
        vYY := SUBSTR(p_ym,3,2);

        -- 月をA～Lに変換
        CASE TO_NUMBER(SUBSTR(p_ym,5,2))
          WHEN 1 THEN vMM := 'A';
          WHEN 2 THEN vMM := 'B';
          WHEN 3 THEN vMM := 'C';
          WHEN 4 THEN vMM := 'D';
          WHEN 5 THEN vMM := 'E';
          WHEN 6 THEN vMM := 'F';
          WHEN 7 THEN vMM := 'G';
          WHEN 8 THEN vMM := 'H';
          WHEN 9 THEN vMM := 'I';
          WHEN 10 THEN vMM := 'J';
          WHEN 11 THEN vMM := 'K';
          WHEN 12 THEN vMM := 'L';
          ELSE NULL;
        END CASE;

        vReturn := vYY || vMM;

        RETURN vReturn;
      END;
   /*******************************************************************************
      タイプ : プロシジャ
      名前   : CSVテーブル変換
      機能   : CSV形式の生産計画レコードを項目毎に分解する
    --------------------------------------------------------------------------------
      パラメタ一覧
        名前    : 機能
    --------------------------------------------------------------------------------
        p_csv              :  IN  CSVレコード
        p_tbl              : OUT  項目テーブル
    *******************************************************************************/
      PROCEDURE pr_csvToTbl(
                  p_csv                IN VARCHAR
                 ,p_tbl               OUT csv_type)
      IS

        vPos        PLS_INTEGER := 0;                   /* 区切り文字位置 */
        vPosOld     PLS_INTEGER := 1;                   /* 区切り文字検索開始位置 */
        vItemCount  PLS_INTEGER := 0;                   /* 項目要素番号 */
        vItemValue  VARCHAR(100);                       /* 項目値 */

      BEGIN

        WHILE TRUE LOOP
          -- 区切り文字(,)を検索しながらCSVレコードを項目毎に分解する
          vItemCount := vItemCount + 1;
          vPos := INSTRB(p_csv,',',vPosOld);
          IF vPos = 0 THEN
            vItemValue := SUBSTRB(p_csv,vPosOld);
          ELSE
            vItemValue := SUBSTRB(p_csv,vPosOld,vPos - vPosOld);
          END IF;
          vPosOld := vPos + 1;

          CASE vItemCount
              WHEN 1 THEN p_tbl.SrcRecNo := vItemValue;
              -- @2010/04/19 MOD CR)Kani 1.0次IT障害(IT11-013)修正マージ漏れ --->>
              -- WHEN 2 THEN p_tbl.BudgetGroup := vItemValue;
              -- WHEN 3 THEN p_tbl.Item := vItemValue;
              -- WHEN 4 THEN p_tbl.Revi := vItemValue;
              WHEN 2 THEN p_tbl.BudgetGroup := NVL(RTRIM(vItemValue),' ');
              WHEN 3 THEN p_tbl.Item := NVL(RTRIM(vItemValue),' ');
              WHEN 4 THEN p_tbl.Revi := NVL(RTRIM(vItemValue),' ');
              -- @2010/04/19 MOD CR)Kani 1.0次IT障害(IT11-013)修正マージ漏れ ---<<
              WHEN 5 THEN p_tbl.EquivalenModule := RTRIM(vItemValue);
              WHEN 6 THEN p_tbl.RpSched := RTRIM(vItemValue);
              WHEN 7 THEN p_tbl.RpQty1 := RTRIM(vItemValue);
              WHEN 8 THEN p_tbl.RpQty2 := RTRIM(vItemValue);
              WHEN 9 THEN p_tbl.RpQty3 := RTRIM(vItemValue);
              WHEN 10 THEN p_tbl.RpQty4 := RTRIM(vItemValue);
              WHEN 11 THEN p_tbl.RpQty5 := RTRIM(vItemValue);
              WHEN 12 THEN p_tbl.RpQty6 := RTRIM(vItemValue);
              WHEN 13 THEN p_tbl.RpQty7 := RTRIM(vItemValue);
              WHEN 14 THEN p_tbl.RpQty8 := RTRIM(vItemValue);
              WHEN 15 THEN p_tbl.RpQty9 := RTRIM(vItemValue);
              WHEN 16 THEN p_tbl.RpQty10 := RTRIM(vItemValue);
              WHEN 17 THEN p_tbl.RpQty11 := RTRIM(vItemValue);
              WHEN 18 THEN p_tbl.RpQty12 := RTRIM(vItemValue);
              WHEN 19 THEN p_tbl.RpQty13 := RTRIM(vItemValue);
              WHEN 20 THEN p_tbl.RpQty14 := RTRIM(vItemValue);
              WHEN 21 THEN p_tbl.RpQty15 := RTRIM(vItemValue);
              WHEN 22 THEN p_tbl.RpQty16 := RTRIM(vItemValue);
              WHEN 23 THEN p_tbl.RpQty17 := RTRIM(vItemValue);
              WHEN 24 THEN p_tbl.RpQty18 := RTRIM(vItemValue);
              WHEN 25 THEN p_tbl.RpQty19 := RTRIM(vItemValue);
              WHEN 26 THEN p_tbl.RpQty20 := RTRIM(vItemValue);
              WHEN 27 THEN p_tbl.RpQty21 := RTRIM(vItemValue);
              WHEN 28 THEN p_tbl.RpQty22 := RTRIM(vItemValue);
              WHEN 29 THEN p_tbl.RpQty23 := RTRIM(vItemValue);
              WHEN 30 THEN p_tbl.RpQty24 := RTRIM(vItemValue);
              WHEN 31 THEN p_tbl.RpQty25 := RTRIM(vItemValue);
              WHEN 32 THEN p_tbl.RpQty26 := RTRIM(vItemValue);
              WHEN 33 THEN p_tbl.RpQty27 := RTRIM(vItemValue);
              WHEN 34 THEN p_tbl.RpQty28 := RTRIM(vItemValue);
              WHEN 35 THEN p_tbl.RpQty29 := RTRIM(vItemValue);
              WHEN 36 THEN p_tbl.RpQty30 := RTRIM(vItemValue);
              WHEN 37 THEN p_tbl.RpQty31 := RTRIM(vItemValue);
              WHEN 38 THEN p_tbl.RpQtySUM := RTRIM(vItemValue);
              ELSE NULL;
          END CASE;


          IF vPos > 0 THEN
            NULL;
          ELSE
            EXIT;
          END IF;

        END LOOP;
      END;
     /*******************************************************************************
      タイプ : プロシジャ
      名前   : [繰返計画保守ヘッダTK I/F] レコード作成
      機能   : 生産計画情報から[繰返計画保守ヘッダTK I/F] レコードを作成する
    --------------------------------------------------------------------------------
      パラメタ一覧
        名前    : 機能
    --------------------------------------------------------------------------------
        p_process_id       : IN  プロセスID
        p_ccn              : IN  CCN
        p_csv              : IN  生産計画レコード
        p_rpsched          : IN  スケジュール
        p_rpdate           : IN  要求日
        p_mode             : IN  処理モード
    *******************************************************************************/
      PROCEDURE pr_insert_v601d(
                  p_process_id         IN c_v601d.process_id%TYPE
                 ,p_ccn                IN c_v601d.ccn%TYPE
                 ,p_csv                IN csv_type
                 ,p_rpsched            IN c_v602d.RP_SCHED%TYPE
                 ,p_rpdate             IN DATE
                 -- @2010/03/10 ADD CR)Kani 1.5次 --->>
                 ,p_masLoc             IN c_v601d.MAS_LOC%TYPE
                 -- @2010/03/10 ADD CR)Kani 1.5次 ---<<
                 ,p_mode               IN c_v601d.PROC_MODE%TYPE
                 ,p_rescode            IN c_v601d.RES_CODE%TYPE
      )
      IS

      BEGIN
/*
-- ADD >>
        -- 1.0次専用
       FOR rec IN cur_isDeleteItemExists(
                                         p_process_id => p_process_id
                                        ,p_Ccn => p_ccn
                                        ,p_Item => p_csv.Item
                                        ,p_Revi => p_csv.Revi
                                        ,p_RpSched => p_rpsched
                                        )
       LOOP
        -- キーが同一のレコードが存在する場合はINSERTをスキップ
        GOTO FINALLY;
       END LOOP;

-- ADD <<
*/
        INSERT INTO C_V601D
          (
             PROCESS_ID                                    /* プロセスID           */
            ,CCN                                           /* 会社コード           */
            ,MAS_LOC                                       /* マスターロケーション */
            ,ITEM                                          /* 品目                 */
            ,REVISION                                      /* 版数                 */
            ,RP_SCHED                                      /* スケジュール         */
            ,PROC_MODE                                     /* 処理モード           */
            ,RTNG_USED                                     /* 工順使用             */
            ,BOM_USED                                      /* 部品表使用           */
            ,AUTO_CREATE                                   /* 自動生成フラグ       */
            ,LOCATION                                      /* ロケーション         */
            ,CONFIG_DATE                                   /* 構成日               */
            ,SRC_REC_NO                                    /* 元レコードNo         */
            ,RES_CODE                                      /* 処理結果コード       */
            ,INSERT_DTM
            ,INSERT_PROGRAM
            ,INSERT_ID
            ,UPDATE_DTM
            ,UPDATE_PROGRAM
            ,UPDATE_ID
          )
          VALUES(
            p_process_id                                   /* プロセスID           */
           ,p_ccn                                          /* 会社コード           */
           -- @2010/03/10 MOD CR)Kani 1.5次 --->>
           --,NVL((SELECT A.MAS_LOC FROM C_X113D A WHERE A.CCN = p_ccn AND A.BUDGET_GROUP = p_csv.BudgetGroup),' ')
           ,p_masLoc
           -- @2010/03/10 MOD CR)Kani 1.5次 --->>
                                                           /* マスターロケーション */
           ,p_csv.Item                                     /* 品目                 */
           ,p_csv.Revi                                     /* 版数                 */
           ,p_rpsched                                      /* スケジュール         */
           ,p_mode                                         /* 処理モード           */
           ,c_rtng_used                                    /* 工順使用             */
           ,c_bom_used                                     /* 部品表使用           */
           ,c_auto_create                                  /* 自動生成フラグ       */
           ,(SELECT
                    BGLR.LOCATION
               FROM
                    C_X114D BGLR -- Budget_Group and location Relationship information
                      INNER JOIN LOC LC --Inventory Location information
                        ON LC.CCN = BGLR.CCN
                       AND LC.MAS_LOC = BGLR.MAS_LOC
                       AND LC.LOCATION = BGLR.LOCATION
                       AND LC.TYPE_ = c_loc_type
              WHERE
                    BGLR.BUDGET_GROUP = p_csv.BudgetGroup
                AND BGLR.EFFBEG_DATE     = (SELECT
                                                   MAX(BGLR2.EFFBEG_DATE)
                                              FROM
                                                   C_X114D BGLR2 -- Budget_Group and location Relationship information
                                                     INNER JOIN LOC LC --Inventory Location information
                                                       ON LC.CCN = BGLR2.CCN
                                                      AND LC.MAS_LOC = BGLR2.MAS_LOC
                                                      AND LC.LOCATION = BGLR2.LOCATION
                                                      AND LC.TYPE_ = c_loc_type
                                             WHERE
                                                   BGLR2.BUDGET_GROUP = BGLR.BUDGET_GROUP
                                               AND BGLR2.EFFBEG_DATE <= p_rpdate
                                               AND BGLR2.MAS_LOC = BGLR.MAS_LOC
                                               AND BGLR2.CCN = BGLR.CCN
                                            )
                AND ROWNUM = 1
             )                                              /* ロケーション         */
           ,''                                              /* 構成日               */
           ,p_csv.SrcRecNo                                  /* 元レコードNo         */
           ,p_rescode                                       /* 処理結果コード       */
           ,p_update_dtm
           ,p_update_program
           ,p_update_id
           ,p_update_dtm
           ,p_update_program
           ,p_update_id
          );
        <<FINALLY>>
        NULL;
      END ;

    /*******************************************************************************
      タイプ : プロシジャ
      名前   : [繰返計画保守明細TK I/F] レコード作成
      機能   : 生産計画情報から[繰返計画保守明細TK I/F] レコードを作成する
    --------------------------------------------------------------------------------
      パラメタ一覧
        名前    : 機能
    --------------------------------------------------------------------------------
        p_process_id       : IN  プロセスID
        p_ccn              : IN  CCN
        p_csv              : IN  生産計画レコード
        p_rpsched          : IN  スケジュール
        p_date      　     : IN  要求日
    *******************************************************************************/
      PROCEDURE pr_insert_v602d(
                  p_process_id         IN c_v602d.process_id%TYPE
                 ,p_ccn                IN c_v602d.ccn%TYPE
                 ,p_csv                IN csv_type
                 ,p_rpsched            IN c_v602d.RP_SCHED%TYPE
                 -- @2010/03/10 ADD CR)Kani 1.5次 --->>
                 ,p_masLoc             IN c_v602d.MAS_LOC%TYPE
                 -- @2010/03/10 ADD CR)Kani 1.5次 ---<<
                 ,p_date               IN c_v602d.RP_DATE%TYPE)
      IS
        vQty                       C_v602D.RP_QTY%TYPE;
        vProcMode                  C_v602D.PROC_MODE%TYPE;
        vRpRcCode                  RP_SCHED.RP_RC_CODE%TYPE;

      BEGIN

        -- @2010/03/10 ADD CR)Kani 1.5次 --->>
        -- 実績が計上されている場合は何もしない
        vRpRcCode := '';
        FOR rec IN cur_Check_Complecation(
                                          p_Ccn => p_Ccn
                                         ,p_MasLoc => p_masLoc
                                         ,p_Item => p_csv.Item
                                         ,p_Revi => p_csv.Revi
                                         ,p_RpSched => p_rpsched
                                         ,p_RpDate => p_date)
        LOOP
          vRpRcCode := rec.RP_RC_CODE;
        END LOOP;
        IF vRpRcCode = c_rp_completion THEN
          RETURN;
        END IF;
        -- @2010/03/10 ADD CR)Kani 1.5次 ---<<
        -- 計画数の取得
        vQty := fn_getQty(p_csv,p_date);

        -- 処理モード設定
        IF vQty = 0 then
          vProcMode := 'D';
        ELSE
          vProcMode := 'C';
        END IF;

        INSERT INTO C_V602D(
             PROCESS_ID                                    /* プロセスID           */
            ,CCN                                           /* 会社コード           */
            ,MAS_LOC                                       /* マスターロケーション */
            ,ITEM                                          /* 品目                 */
            ,REVISION                                      /* 版数                 */
            ,RP_SCHED                                      /* スケジュール         */
            ,RP_DATE                                       /* 要求日               */
            ,PROC_MODE                                     /* 処理モード           */
            ,RP_QTY                                        /* 計画数               */
            ,BUDGET_GROUP                                  /* 予算単位             */
            ,RES_CODE                                      /* 処理結果コード       */
            ,INSERT_DTM
            ,INSERT_PROGRAM
            ,INSERT_ID
            ,UPDATE_DTM
            ,UPDATE_PROGRAM
            ,UPDATE_ID
         )
          VALUES(
             p_process_id                                  /* プロセスID           */
            ,p_ccn                                         /* 会社コード           */
           -- @2010/03/10 MOD CR)Kani 1.5次 --->>
           -- ,NVL((SELECT A.MAS_LOC FROM C_X113D A WHERE A.CCN = p_ccn AND A.BUDGET_GROUP = p_csv.BudgetGroup),' ')
            ,p_masLoc
           -- @2010/03/10 MOD CR)Kani 1.5次 ---<<
                                                           /* マスターロケーション */
            ,p_csv.Item                                    /* 品目                 */
            ,p_csv.Revi                                    /* 版数                 */
            ,p_rpsched                                     /* スケジュール         */
            ,p_date                                        /* 要求日               */
            ,vProcMode                                     /* 処理モード           */
            ,vQty                                          /* 計画数               */
            ,p_csv.BudgetGroup                             /* 予算単位             */
            ,''                                            /* 処理結果コード       */
            ,p_update_dtm
            ,p_update_program
            ,p_update_id
            ,p_update_dtm
            ,p_update_program
            ,p_update_id
          );
      END ;

  ------------------------------------
  -- 主処理
  ------------------------------------
  BEGIN

    ------------------------------------
    -- 自動生成フラグ設定値を汎用マスタから取得
    ------------------------------------
    FOR rec IN cur_get_CreateRpBomValue(p_ccn)
    LOOP
      c_auto_create := rec.CreateRpBom;
    END LOOP;

    ------------------------------------
    -- 同一プロセスIDのレコードを削除
    ------------------------------------
    -- [繰返計画保守ヘッダTK I/F]
    DELETE FROM C_V601D
     WHERE PROCESS_ID = p_process_id;
    -- [繰返計画保守明細TK I/F]
    DELETE FROM C_V602D
     WHERE PROCESS_ID = p_process_id;

    -- @2010/03/10 ADD CR)Kani 1.5次 --->>
    -- [生産計画変更履歴ヘッダワーク]
    DELETE FROM C_B301D
     WHERE PROCESS_ID = p_process_id;
    -- [生産計画変更履歴明細ワーク]
    DELETE FROM C_B302D
     WHERE PROCESS_ID = p_process_id;
    -- @2010/03/10 ADD CR)Kani 1.5次 ---<<

    ------------------------------------
    -- CSVからレコード抽出
    ------------------------------------
   vFile := p_file;

/* DEBUG用 --->>
DBMS_LOB.CREATETEMPORARY(vfile,false);
vDrecord := '1,01T01,EV-SECOND03, ,100,201003,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31' || chr(13) || chr(10) ;
DBMS_LOB.WRITEAPPEND (vfile,LENGTH(vDrecord),vDrecord);
vDrecord := '2,52P20,EV-PP6R5R70,A,100,201002,0,0,0,0,0,101,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,101'|| chr(13) || chr(10) ;
DBMS_LOB.WRITEAPPEND (vfile,LENGTH(vDrecord),vDrecord);
 DEBUG用 ---<< */

    WHILE TRUE LOOP
      vRpSched := '';
      vPos := DBMS_LOB.INSTR(vFile,CONCAT(CHR(13),CHR(10)),vPosOld);

      IF vPos > 0 THEN
        -- 1行取得
        vRecord := DBMS_LOB.SUBSTR(vFile,vPos-vPosOld,vPosOld);
        vPosOld := vPos + 2;

        -- CSVを分解
        vCsvRecord := NULL;
        pr_csvToTbl(vRecord,vCsvRecord);

        IF vCsvRecord.SrcRecNo IS NULL Then
         GOTO NEXTRECORD;
        END IF;

        -- 品番、予算単位、年月をキーに[生産計画変更履歴ヘッダ]からスケジュールを取得する
        FOR rec IN cur_get_Schedule( p_Item => vCsvRecord.Item
                                    ,p_Revi =>vCsvRecord.Revi
                                    ,p_Ccn => p_ccn
                                    ,p_BudgetGroup => vCsvRecord.BudgetGroup
                                    ,p_RpYm => vCsvRecord.RpSched)
        LOOP
          vRpSched := rec.RP_SCHED;
        END LOOP;

        IF vRpSched IS NULL THEN
          -- [生産計画変更履歴ヘッダ]からスケジュールが取得できなかった場合
          FOR i IN 1..vMaxBudgetSeq.COUNT LOOP
            -- 今回の処理で扱ったスケジュールリストから同一キーのスケジュール値を検索。
            -- 検索できた場合、連番部分をインクリメントしてスケジュールの値を生成。
            IF vMaxBudgetSeq(i).RP_YM = vCsvRecord.RpSched THEN
              v201dR := vMaxBudgetSeq(i);
              vRpSched := v201dR.RP_SCHED;
              vRpSched :=SUBSTR(vRpSched,1,3) || TO_CHAR((TO_NUMBER(SUBSTR(vRpSched,4,5)) + 1),'FM00000');
              v201dR.RP_SCHED := vRpSched;
              vMaxBudgetSeq(i) := v201dR;
            END IF;
          END LOOP;

          IF vRpSched IS NULL THEN
            -- 連番採番単位内での最大スケジュールを取得し、連番部分をインクリメントしてスケジュールの値を生成。
            FOR rec IN cur_get_MaxSchedule(vCsvRecord.RpSched)
            LOOP
              vRpSched := SUBSTR(rec.RP_SCHED,1,3) || TO_CHAR((TO_NUMBER(SUBSTR(rec.RP_SCHED,4,5)) + 1),'FM00000');
              v201dR.RP_YM        := vCsvRecord.RpSched;
              v201dR.RP_SCHED     := vRpSched;
              vMaxBudgetSeq(vMaxBudgetSeq.COUNT + 1) := v201dR;
            END LOOP;
          END IF;

          IF  vRpSched IS NULL THEN
            -- 既存レコードなし
            vRpSched := fn_yyyymmToyya(vCsvRecord.RpSched) || '00001';
            v201dR.RP_YM        := vCsvRecord.RpSched;
            v201dR.RP_SCHED     := vRpSched;
            vMaxBudgetSeq(vMaxBudgetSeq.COUNT + 1) := v201dR;
          ELSE
            -- 既存レコードあり
            NULL;
          END IF;
        END IF;

/*
        IF p_isDelete = '1' THEN
         -- この処理は1.0次専用
         -- [繰返計画保守ヘッダTK I/F] 削除
         -- 生産履歴Tに登録されている同一品番・予算単位のレコードのうち
         -- まだ削除されていない(RP_SCHEDに存在する)ものだけ削除する。
        FOR rec IN cur_get_DeleteRpSched( p_Ccn => p_ccn
                                         ,p_Item => vCsvRecord.Item
                                         ,p_Revi => vCsvRecord.Revi
                                         ,p_BudgetGroup => vCsvRecord.BudgetGroup)
         LOOP
           pr_insert_v601d(p_process_id => p_process_id
                           ,p_ccn => p_ccn
                           ,p_csv => vCsvRecord
                           ,p_mode => 'E'
                           ,p_rpsched => rec.RP_SCHED
                           ,p_rpdate => NULL);
         END LOOP;

       ELSE
*/
       -- @2010/03/10 ADD CR)Kani 1.5次 --->>

       -- 調整日と同一月で過去日を含む場合は差分調整を行う
       vAdjustCsvRecord := vCsvRecord;
       IF vCsvRecord.RpSched = TO_CHAR(p_adjustDate,'yyyymm') THEN
         vAdjustCsvRecord := fn_adjustQty(vCsvRecord,p_businessDate,p_adjustDate);
       END IF;

       -- マスタLOC取得
       vMasLoc := ' ';
       FOR rec IN cur_getMasLoc(
                                p_ccn => p_ccn
                               ,p_BudgetGroup => vCsvRecord.BudgetGroup)
       LOOP
         IF rec.MAS_LOC IS NOT NULL THEN
           vMasLoc := rec.MAS_LOC;
         END IF;
       END LOOP;
       -- @2010/03/10 ADD CR)Kani 1.5次 ---<<

       -- @2010/04/28 ADD CR)Kani 1.5次 --->>
       -- 入力チェック
       vResCode := fn_isError(vAdjustCsvRecord);
       -- @2010/04/28 ADD CR)Kani 1.5次 ---<<

        -- [繰返計画保守ヘッダTK I/F] 登録
        pr_insert_v601d(p_process_id => p_process_id
                       ,p_ccn => p_ccn
                        -- @2010/03/15 MOD CR)Kani 1.5次 --->>
--                       ,p_csv => vCsvRecord
                       ,p_csv => vAdjustCsvRecord
                        -- @2010/03/15 MOD CR)Kani 1.5次 ---<<
                       ,p_mode => 'C'
                       ,p_rpsched => vRpSched
                        -- @2010/03/10 ADD CR)Kani 1.5次 --->>
                       ,p_masLoc => vMasLoc
                       -- @2010/03/10 ADD CR)Kani 1.5次 ---<<
                       ,p_rpdate => TO_DATE(vCsvRecord.RpSched,'YYYYMM')
                       ,p_rescode => vResCode
        );
        -- @2010/03/10 ADD CR)Kani 1.5次 --->>
        -- [生産計画変更履歴ヘッダーワーク] 登録
        pr_insert_b301d(
                  p_process_id         => p_process_id             /* プロセスID           */
                 ,p_ccn                => p_ccn                    /* 会社コード           */
                 ,p_item               => vCsvRecord.ITEM          /* 品目                 */
                 ,p_revision           => vCsvRecord.REVI          /* 版数                 */
                 ,p_budget_group       => vCsvRecord.BudgetGroup   /* 予算単位             */
                 ,p_rp_ym              => vCsvRecord.RpSched       /* 年月                 */
                 ,p_rp_sched           => vRpSched                 /* スケジュール         */
                 ,p_cur_import_date    => p_BusinessDate           /* マスターロケーション */
                 ,p_mas_loc            => vMasLoc                  /* 今回取込日付         */
                 ,p_update_dtm         => p_update_dtm
                 ,p_update_program     => p_update_program
                 ,p_update_id          => p_update_id);
        -- @2010/03/10 ADD CR)Kani 1.5次 ---<<

        -- [繰返計画保守明細TK I/F] 登録
        vDayInMonth := EXTRACT(DAY FROM LAST_DAY(TO_DATE(vCsvRecord.RpSched,'YYYYMM')));
        IF vDayInMonth > 31 THEN
          vDayInMonth := 31;
        END IF;

        FOR vRpDay IN 1..vDayInMonth LOOP
          pr_insert_v602d(p_process_id => p_process_id
                         ,p_ccn => p_ccn
                        -- @2010/03/15 MOD CR)Kani 1.5次 --->>
--                       ,p_csv => vCsvRecord
                         ,p_csv => vAdjustCsvRecord
                        -- @2010/03/15 MOD CR)Kani 1.5次 ---<<
                         ,p_rpsched => vRpSched
                         -- @2010/03/10 ADD CR)Kani 1.5次 --->>
                         ,p_masLoc => vMasLoc
                         -- @2010/03/10 ADD CR)Kani 1.5次 ---<<
                         ,p_date => TO_DATE(vCsvRecord.RpSched || TO_CHAR(vRpDay,'00'),'FMYYYYMMDD'));

          -- @2010/03/10 ADD CR)Kani 1.5次 --->>
          -- [生産計画変更履歴ヘッダーワーク] 登録
          vDate := TO_DATE(vCsvRecord.RpSched || TO_CHAR(vRpDay,'00'),'FMYYYYMMDD');
          pr_insert_b302d(
                  p_process_id         => p_process_id             /* プロセスID           */
                 ,p_ccn                => p_ccn                    /* 会社コード           */
                 ,p_item               => vCsvRecord.ITEM          /* 品目                 */
                 ,p_revision           => vCsvRecord.REVI          /* 版数                 */
                 ,p_budget_group       => vCsvRecord.BudgetGroup   /* 予算単位             */
                 ,p_rp_ym              => vCsvRecord.RpSched       /* 年月                 */
                 ,p_rp_date            => vDate                    /* 要求日         */
                 ,p_cur_qty            => fn_getQty(vAdjustCsvRecord,vDate)  /* 今回計画数     */
                 ,p_cur_import_qty     => fn_getQty(vCsvRecord,vDate)        /* 今回取込計画数 */
                 ,p_cur_adjust_qty     => fn_getQty(vAdjustCsvRecord,vDate) - fn_getQty(vCsvRecord,vDate)   /* 今回調整計画数 */
                 ,p_update_dtm         => p_update_dtm
                 ,p_update_program     => p_update_program
                 ,p_update_id          => p_update_id);
          -- @2010/03/10 ADD CR)Kani 1.5次 ---<<

        END LOOP;
 /*
       END IF;
*/
        <<NEXTRECORD>>
        NULL;
      ELSE
        -- 最終行到達
        EXIT;
      END IF;
    END LOOP;
/* DEBUG用 --->>
DBMS_LOB.FREETEMPORARY(vfile);
DEBUG用 ---<<*/

  END pr_set_v601d;



END C_B0101Q;
/
