CREATE OR REPLACE PACKAGE C_F0907Q AS
  /*******************************************************************************
    タイプ : パッケージ
    機能   : 実績原価照会情報作成
    概要   : [実績原価積上情報]および[実績原価積上情報]から実績原価照会画面に
             表示する情報を抽出し、[実績原価照会ワーク]に追加する。
    名前   : C_F0907Q
    履歴   :
      2014-01-30  FW)ISHIGURO  新規作成   V1.1
      2014-06-04  FW)ISHIGURO  修正       V1.2
        1)  部品表検索時、対象年月の月末日で有効期間チェックするように修正
        2)  選択品の判定として、親品目がダミーで選択フラグが'Y'を追加する。
            また、親品目がダミーで選択品フラグが'Y'のとき、代表構成品として
            ALT_COMPが空白の構成品で順序番号が最も小さいものだけを処理する。
        3)  金額を小数点以下3桁まで計算（小数点以下第4位を四捨五入）するように修正
            (OT-009, 2014-06-11)
        4)  顧客支給品の場合は部品表展開しないように修正 (2014-06-13,24)
        5)  比較対象が当期標準原価で、[標準原価積上情報], [標準原価積上情報（内訳）]
            が存在しない場合、[原価品目]品目原価(21)を使用するように修正 (2014-06-13)
      2014-08-18  FW)ISHIGURO  修正       V1.3
        1)  下位構成品情報を取得するとき、親品目が購入品ならば、
            仕入先支給品の無償品のみを対象とする。
      2014-12-16  FW)MAKITA    修正       V1.4
        1)  四捨五入処理を除外。
      2018-01-26  FJ)MIYAGAWA  修正       V2.0
        1)  G2移行対応（BOM → S_MLBOM 参照に変更）
      2018-03-12  FJ)TATAMI    修正       V2.1
        1)  USER2で確認していた選択品番の親を、
            USER_ALPHA2の18バイト目でも確認するように処理を追加
      2018-03-12  FJ)Shige     修正       V2.2
        1) V2.0で選択使用の優先順位が正しく取得出来ていなかった
           のを修正。
  *******************************************************************************/

  -- [実績原価照会ワーク]を作成
  PROCEDURE pr_make_f301d(
      p_process_id          IN  C_F301D.PROCESS_ID%TYPE
    , p_ccn                 IN  C_F301D.CCN%TYPE
    , p_item                IN  C_F301D.ITEM%TYPE
    , p_revision            IN  C_F301D.REVISION%TYPE
    , p_year_month          IN  VARCHAR2
    , p_target_year_month   IN  VARCHAR2
    , p_res_code            OUT VARCHAR2
  );

END C_F0907Q;
/


CREATE OR REPLACE PACKAGE BODY C_F0907Q AS
  ----------------------------------------------
  -- グローバル定数定義
  ----------------------------------------------
  c_program_name        CONSTANT  VARCHAR2(8)   :=  'C_F0907Q';
  c_res_code_ok         CONSTANT  VARCHAR2(1)   :=  '0';                                -- 正常終了
  c_res_code_error      CONSTANT  VARCHAR2(1)   :=  '2';                                -- 異常終了
  c_glovia_null_string  CONSTANT  VARCHAR2(1)   :=  ' ';                                -- 空値（Glovia.com仕様）
  c_glovia_yes          CONSTANT  VARCHAR2(1)   :=  'Y';                                -- YES（Glovia.com仕様）
  c_mas_loc_all         CONSTANT  VARCHAR2(3)   :=  'ALL';                              -- マスタLOC：全社
  c_bcr_type_std        CONSTANT  VARCHAR2(3)   :=  'STD';                              -- BCR種別：標準
  c_bcr_type_cur        CONSTANT  VARCHAR2(3)   :=  'CUR';                              -- BCR種別：現在
  c_max_past            CONSTANT  DATE          :=  TO_DATE( '18000101', 'YYYYMMDD' );  -- 最大過去
  c_max_future          CONSTANT  DATE          :=  TO_DATE( '20991231', 'YYYYMMDD' );  -- 最大未来

  ----------------------------------------------
  -- グローバル変数定義
  ----------------------------------------------
  g_active_proc         CHAR(30);                 -- 実行中プロシジャ名

  ----------------------------------------------
  -- グローバルプロシジャ・ファンクション定義
  ----------------------------------------------

  -- 下位構成品実績原価照会情報設定
  PROCEDURE pr_set_comp_item_info(
      p_process_id          IN  C_F301D.PROCESS_ID%TYPE
    , p_ccn                 IN  C_F301D.CCN%TYPE
    , p_item                IN  C_F301D.ITEM%TYPE
    , p_revision            IN  C_F301D.REVISION%TYPE
    , p_year_month          IN  VARCHAR2
    , p_target_year_month   IN  VARCHAR2
    , p_required_qty        IN  C_F301D.REQUIRED_QTY%TYPE
    , p_res_code            OUT VARCHAR2
  );

  -- 実績原価照会情報追加/更新
  PROCEDURE pr_set_item_info(
      p_process_id          IN  C_F301D.PROCESS_ID%TYPE
    , p_ccn                 IN  C_F301D.CCN%TYPE
    , p_item                IN  C_F301D.ITEM%TYPE
    , p_revision            IN  C_F301D.REVISION%TYPE
    , p_year_month          IN  VARCHAR2
    , p_target_year_month   IN  VARCHAR2
    , p_lvl                 IN  C_F301D.LVL%TYPE
    , p_required_qty        IN  C_F301D.REQUIRED_QTY%TYPE
    , p_res_code            OUT VARCHAR2
  );


  /*******************************************************************************
    タイプ : プロシジャ
    機能   : 実績原価照会情報作成
    概要   : [実績原価積上情報]および[実績原価積上情報]から実績原価照会画面に
             表示する情報を抽出し、[実績原価照会ワーク]に追加する。
    名前   : pr_make_f301d
    ------------------------------------------------------------------------------
    パラメタ一覧
      p_process_id        : IN  プロセスID
      p_ccn               : IN  会社コード
      p_item              : IN  品目
      p_revision          : IN  版数
      p_year_month        : IN  指定年月 (YYYYMM)
      p_target_year_month : IN  比較対象年月 (NULL/YYYYMM)
      p_res_code          : OUT 処理結果コード
  *******************************************************************************/
  PROCEDURE pr_make_f301d(
      p_process_id          IN  C_F301D.PROCESS_ID%TYPE
    , p_ccn                 IN  C_F301D.CCN%TYPE
    , p_item                IN  C_F301D.ITEM%TYPE
    , p_revision            IN  C_F301D.REVISION%TYPE
    , p_year_month          IN  VARCHAR2
    , p_target_year_month   IN  VARCHAR2
    , p_res_code            OUT VARCHAR2
  )
  IS
    v_rec_count           NUMBER;                   -- レコード件数
    v_res_code            VARCHAR2(1);              -- 処理結果コード
  BEGIN
    -- 実行中プロシジャ名を退避、設定
    g_active_proc := 'pr_make_f301d';
    -- デフォールトの処理結果コードとして正常終了を設定
    p_res_code := c_res_code_ok;

    -- [実績原価照会ワーク]を削除
    DELETE
    FROM    C_F301D f
    WHERE   f.PROCESS_ID = p_process_id;

    -- 指定品目(パラメタの品目)の実績原価情報を取得、設定
    pr_set_item_info(
        p_process_id          =>  p_process_id
      , p_ccn                 =>  p_ccn
      , p_item                =>  p_item
      , p_revision            =>  p_revision
      , p_year_month          =>  p_year_month
      , p_target_year_month   =>  p_target_year_month
      , p_lvl                 =>  1
      , p_required_qty        =>  1
      , p_res_code            =>  v_res_code
    );

    -- 正常終了でなかった場合
    IF v_res_code != c_res_code_ok THEN
      p_res_code := v_res_code;
      GOTO lb_error_exit;
    END IF;

    -- 下位構成品の実績原価情報の取得、追加/更新
    pr_set_comp_item_info(
        p_process_id          =>  p_process_id
      , p_ccn                 =>  p_ccn
      , p_item                =>  p_item
      , p_revision            =>  p_revision
      , p_year_month          =>  p_year_month
      , p_target_year_month   =>  p_target_year_month
      , p_required_qty        =>  1
      , p_res_code            =>  v_res_code
    );
  
    -- 正常終了でなかった場合
    IF v_res_code != c_res_code_ok THEN
      p_res_code := v_res_code;
      GOTO lb_error_exit;
    END IF;

    COMMIT;
    RETURN;

<<lb_error_exit>>
    ROLLBACK;
    RETURN;

  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      -- 処理結果コードに異常終了を設定
      p_res_code := c_res_code_error;
      RETURN;

  END pr_make_f301d;


  /*******************************************************************************
    タイプ : プロシジャ
    機能   : 下位構成品実績原価照会情報設定
    概要   : 下位構成品を取得し、その実績原価照会情報を設定する。
    名前   : pr_set_comp_item_info
    ------------------------------------------------------------------------------
    パラメタ一覧
      p_process_id        : IN  プロセスID
      p_ccn               : IN  会社コード
      p_item              : IN  品目
      p_revision          : IN  版数
      p_year_month        : IN  指定年月 (YYYYMM)
      p_target_year_month : IN  比較対象年月 (NULL/YYYYMM)
      p_required_qty      : IN  必要数
      p_res_code          : OUT 処理結果コード
  *******************************************************************************/
  PROCEDURE pr_set_comp_item_info(
      p_process_id          IN  C_F301D.PROCESS_ID%TYPE
    , p_ccn                 IN  C_F301D.CCN%TYPE
    , p_item                IN  C_F301D.ITEM%TYPE
    , p_revision            IN  C_F301D.REVISION%TYPE
    , p_year_month          IN  VARCHAR2
    , p_target_year_month   IN  VARCHAR2
    , p_required_qty        IN  C_F301D.REQUIRED_QTY%TYPE
    , p_res_code            OUT VARCHAR2
  )
  IS
    v_process_id        S_MLBOM.PROCESS_ID%TYPE;
    v_res_code          VARCHAR2(1);              -- 処理結果コード
    v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

    -- [部品表]から構成品情報を検索
    CURSOR cu_comp_info IS
      WITH bom2 AS
      (
        SELECT    p_ccn                 AS  CCN
                , ITM_SRCE_ITEM         AS  ITEM
                , ITM_SRCE_REV          AS  REVISION
                , ITEM                  AS  COMP_ITEM
                , REVISION              AS  COMP_REV
                , QTY                   AS  COMP_QTY
                , BOM_USEQ              AS  BOM_USEQ
                , EFFBEG                AS  EFFBEG
                , EFFEND                AS  EFFEND
                , c_bcr_type_cur        AS  BCR_TYPE
                , c_glovia_null_string  AS  BCR_ALT
-- 2018/03/12 MOD-S by FJ)Shige V2.2
--                , c_glovia_null_string  AS  ALT_COMP
                , ALT                   AS ALT_COMP
-- 2018/03/12 MOD-E
        FROM      S_MLBOM
        WHERE     PROCESS_ID = v_process_id
      )
      SELECT        b.COMP_ITEM
                  , b.COMP_REV
                  , b.COMP_QTY
                  , i.MAKE
                  , i.PHANTOM
-- 2018/03/12 MOD-S by FJ)TATAMI V2.1
--                  -- 2014-06-04 fw)ishiguro add-start v1.002
--                  SUBSTR(j.user2, 1, 1) AS sel_dummy_flg
--                  -- 2014-06-04 fw)ishiguro add-end
                  , CASE
                      WHEN NVL( SUBSTR( j.USER_ALPHA2, 18, 1 ), c_glovia_null_string ) = c_glovia_yes THEN 'Y'
                      ELSE SUBSTR( j.USER2, 1, 1 )
                      END AS SEL_DUMMY_FLG
-- 2018/03/12 MOD-E
      FROM          bom2 b                                    -- [部品表ワーク]
      INNER JOIN    ITEM_CCN i                                -- [品目マスタ]（構成品）
          ON        i.CCN       = b.CCN
                AND i.ITEM      = b.COMP_ITEM
                AND i.REVISION  = b.COMP_REV
      INNER JOIN    ITEM_CCN j                                -- [品目マスタ]（親品目）
          ON        j.CCN       = b.CCN
                AND j.ITEM      = b.ITEM
                AND j.REVISION  = b.REVISION
      WHERE         b.CCN       = p_ccn
                AND b.BCR_TYPE  = c_bcr_type_cur
                AND b.ITEM      = p_item
                AND b.REVISION  = p_revision
                AND b.BCR_ALT   = c_glovia_null_string
                AND b.ALT_COMP  = c_glovia_null_string
                AND b.COMP_QTY  > 0
                AND LAST_DAY( TO_DATE( p_year_month, 'YYYYMM' ) ) BETWEEN NVL( b.EFFBEG, c_max_past ) AND NVL( b.EFFEND, c_max_future )
                AND (
                          j.MAKE    = c_glovia_yes                                        -- 親品目が製造品であるか、または、
                      OR  EXISTS  (                                                       -- 親品目が（購入品であって）顧客支給品でない
                                    SELECT  1
                                    FROM    ITCCNADD a                                    -- [品目マスタ追加情報]（親品目）
                                    WHERE   a.CCN           = b.CCN
                                        AND a.ITEM          = b.ITEM
                                        AND a.REVISION      = b.REVISION
                                        AND a.CUST_SUPPLIED = c_glovia_null_string
                                  )
                    )
                AND (
                          j.MAKE    = c_glovia_yes                                        -- 親品目が製造品であるか、または、
                      OR  i.PHANTOM = c_glovia_yes                                        -- 下位構成品がダミー品であるか、または、
                      OR  (
                                i.MAT_SUPPLY = c_glovia_yes                               -- 下位構成品が仕入先支給品であり、かつ、
                            AND EXISTS  (                                                 -- 下位構成品が無償支給品である
                                          SELECT  1
                                          FROM    C_A105D x                               -- [外付品目マスタ]（構成品）
                                          WHERE   x.CCN         = b.CCN
                                              AND x.ITEM        = b.COMP_ITEM
                                              AND x.REVISION    = b.COMP_REV
                                              AND x.VEN_PAYMENT = c_glovia_null_string
                                        )
                          )
                    )
      ORDER BY b.bom_useq ASC;

  BEGIN
    -- 実行中プロシジャ名を退避、設定
    v_save_active_proc := g_active_proc;
    g_active_proc := 'pr_set_comp_item_info';
    -- デフォールトの処理結果コードとして正常終了を設定
    p_res_code := c_res_code_ok;

    -- Process_IDの取得
    select TO_CHAR(LAST_PROCESS_ID.NEXTVAL, 'FM00000000') into v_process_id from dual;

    -- s_mlbomの作成（部品表の多段階展開）
    C_R2B02Q.MAIN(
        P_PROCESS_ID    =>  v_process_id
      , P_CCN           =>  p_ccn
      , P_ITEM          =>  p_item
      , P_REVISION      =>  p_revision
      , P_BCR_TYPE      =>  c_bcr_type_cur
      , P_BCR_ALT       =>  ' '
      , P_ASSEM_QTY     =>  '1'
      , P_INCL_COST     =>  'N'
      , P_INCL_ALT      =>  'Y'
      , P_EFFDATE       =>  LAST_DAY( TO_DATE( p_year_month, 'YYYYMM' ) )
      , P_SUMMARY       =>  'N'
      , P_SORT          =>  'C'
      , P_SERIAL_TRACE  =>  'N'
      , P_DMY_PASS      =>  'N'
      , P_ML            =>  'M'
    );

    -- [部品表]から構成品情報を取得
    FOR rec IN cu_comp_info LOOP
      -- 下位構成品が購買品で、ダミー品でない場合
      IF rec.MAKE = c_glovia_null_string AND rec.PHANTOM = c_glovia_null_string THEN
        -- 下位構成品の実績原価情報を取得、設定
        pr_set_item_info(
            p_process_id          =>  p_process_id
          , p_ccn                 =>  p_ccn
          , p_item                =>  rec.COMP_ITEM
          , p_revision            =>  rec.COMP_REV
          , p_year_month          =>  p_year_month
          , p_target_year_month   =>  p_target_year_month
          , p_lvl                 =>  2
          , p_required_qty        =>  p_required_qty * rec.COMP_QTY
          , p_res_code            =>  v_res_code
        );
        -- 正常終了でなかった場合
        IF v_res_code != c_res_code_ok THEN
          p_res_code := v_res_code;
          GOTO lb_exit;
        END IF;
      END IF;

      -- 下位構成品の実績原価情報の取得、追加/更新
      pr_set_comp_item_info(
          p_process_id          =>  p_process_id
        , p_ccn                 =>  p_ccn
        , p_item                =>  rec.COMP_ITEM
        , p_revision            =>  rec.COMP_REV
        , p_year_month          =>  p_year_month
        , p_target_year_month   =>  p_target_year_month
        , p_required_qty        =>  p_required_qty * rec.COMP_QTY
        , p_res_code            =>  v_res_code
      );

      -- 正常終了でなかった場合
      IF v_res_code != c_res_code_ok THEN
        p_res_code := v_res_code;
        GOTO lb_exit;
      END IF;

      EXIT WHEN rec.sel_dummy_flg = c_glovia_yes;
    END LOOP;

<<lb_exit>>
    -- 実行中プロシジャ名を復元
    g_active_proc := v_save_active_proc;
    RETURN;
  END pr_set_comp_item_info;


  /*******************************************************************************
    タイプ : プロシジャ
    機能   : 実績原価照会情報追加/更新
    概要   : [実績原価照会ワーク]を追加または更新(金額、差異を加算)する。
    名前   : pr_set_item_info
    ------------------------------------------------------------------------------
    パラメタ一覧
      p_process_id        : IN  プロセスID
      p_ccn               : IN  会社コード
      p_item              : IN  品目
      p_revision          : IN  版数
      p_year_month        : IN  指定年月 (YYYYMM)
      p_target_year_month : IN  比較対象年月 (NULL/YYYYMM)
      p_lvl               : IN  レベル
      p_required_qty      : IN  必要数
      p_res_code          : OUT 処理結果コード
  *******************************************************************************/
  PROCEDURE pr_set_item_info(
      p_process_id          IN  C_F301D.PROCESS_ID%TYPE
    , p_ccn                 IN  C_F301D.CCN%TYPE
    , p_item                IN  C_F301D.ITEM%TYPE
    , p_revision            IN  C_F301D.REVISION%TYPE
    , p_year_month          IN  VARCHAR2
    , p_target_year_month   IN  VARCHAR2
    , p_lvl                 IN  C_F301D.LVL%TYPE
    , p_required_qty        IN  C_F301D.REQUIRED_QTY%TYPE
    , p_res_code            OUT VARCHAR2
  )
  IS
    v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域
  BEGIN
    -- 実行中プロシジャ名を退避、設定
    v_save_active_proc  :=  g_active_proc;
    g_active_proc       :=  'pr_set_item_info';
    -- デフォールトの処理結果コードとして正常終了を設定
    p_res_code          :=  c_res_code_ok;

    -- [実績原価照会ワーク]を追加または更新(金額、差異を加算)
    MERGE
    INTO  C_F301D f
    USING (
            SELECT      q.ITEM
                      , q.REVISION
                      , q.ITEM_DESC
                      , q.STOCK_UM
                      , p_required_qty                          AS REQUIRED_QTY
                      , q.TARGET_UNIT_PRICE
                      , q.ACT_BUY_UNIT_PRICE
                      , q.TARGET_UNIT_PRICE   * p_required_qty  AS TARGET_AMT
                      , q.ACT_BUY_UNIT_PRICE  * p_required_qty  AS ACT_BUY_AMT
                      , (
                          SELECT  TO_CHAR( COUNT(*) + 1, 'FM0000' )
                          FROM    C_F301D f31                       -- [実績原価照会ワーク]
                          WHERE   f31.process_id = p_process_id
                        ) AS SEQ
            FROM  (
                    SELECT      i.ITEM
                              , i.REVISION
                              , i.DESCRIPTION AS ITEM_DESC
                              , j.STOCK_UM
                              , CASE j.MAKE
                                  WHEN c_glovia_yes THEN                                  -- 製造品の場合
                                    CASE
                                      WHEN p_target_year_month IS NULL THEN               -- 当期標準原価指定の場合
                                        COALESCE( f13t.SUM_VA_COST1, ci.ITEM_COST21, 0 )
                                      ELSE                                                -- 比較対象年月指定の場合
                                        NVL( f24t.SUM_VA_COST1, 0 )
                                      END
                                  ELSE                                                    -- 購入品の場合
                                    CASE
                                      WHEN p_target_year_month IS NULL THEN               -- 当期標準原価指定の場合
                                        COALESCE( f13t.SELF_VA_COST1, ci.ITEM_COST21, 0 )
                                      ELSE                                                -- 比較対象年月指定の場合
                                        NVL( f24t.SELF_VA_COST1, 0 )
                                      END
                                  END AS TARGET_UNIT_PRICE
                              , CASE j.MAKE
                                  WHEN c_glovia_yes THEN                                  -- 製造品の場合
                                    NVL( f24a.SUM_VA_COST1, 0 )
                                  ELSE                                                    -- 購入品の場合
                                    NVL( f24a.SELF_VA_COST1, 0 )
                                  END AS ACT_BUY_UNIT_PRICE
                    FROM        ITEM i                                                    -- [品目マスタ]
                    INNER JOIN  ITEM_CCN j
                      ON        j.CCN           = p_ccn
                            AND j.ITEM          = i.ITEM
                            AND j.REVISION      = i.REVISION
                    LEFT JOIN   C_F103D f13t                                              -- [標準原価積上情報]
                      ON        f13t.CCN        = j.CCN
                            AND f13t.BCR_TYPE   = c_bcr_type_std
                            AND f13t.ITEM       = j.ITEM
                            AND f13t.REVISION   = j.REVISION
                            AND f13t.BCR_ALT    = c_glovia_null_string
                            AND p_target_year_month IS NULL
                    LEFT JOIN   COST_ITM ci                                               -- [原価品目]
                      ON        ci.CCN          = j.CCN
                            AND ci.BCR_TYPE     = c_bcr_type_std
                            AND ci.ITEM         = j.ITEM
                            AND ci.REVISION     = j.REVISION
                            AND ci.BCR_ALT      = c_glovia_null_string
                            AND p_target_year_month IS NULL
                    LEFT JOIN   C_F204D f24t                                              -- [実績原価積上情報]（比較対象年月）
                      ON        f24t.CCN        = j.CCN
                            AND f24t.ITEM       = j.ITEM
                            AND f24t.REVISION   = j.REVISION
                            AND f24t.MAS_LOC    = c_mas_loc_all
                            AND f24t.YEAR_MONTH = p_target_year_month
                    LEFT JOIN   C_F204D f24a                                              -- [実績原価積上情報]（指定年月）
                      ON        f24a.CCN        = j.CCN
                            AND f24a.ITEM       = j.ITEM
                            AND f24a.REVISION   = j.REVISION
                            AND f24a.MAS_LOC    = c_mas_loc_all
                            AND f24a.YEAR_MONTH = p_year_month
                    WHERE       i.ITEM          = p_item
                            AND i.REVISION      = p_revision
                  ) q
          ) v
      ON  (
                f.PROCESS_ID  = p_process_id
            AND f.CCN         = p_ccn
            AND f.ITEM        = p_item
            AND f.REVISION    = p_revision
          )
    WHEN MATCHED THEN
      UPDATE
      SET     f.REQUIRED_QTY  = f.REQUIRED_QTY  + v.REQUIRED_QTY
            , f.TARGET_AMT    = f.TARGET_AMT    + v.TARGET_AMT
            , f.ACT_BUY_AMT   = f.ACT_BUY_AMT   + v.ACT_BUY_AMT
            , f.AMT_DIFF      = f.AMT_DIFF      + ( v.TARGET_AMT - v.ACT_BUY_AMT )
    WHEN NOT MATCHED THEN
      INSERT  (
                  PROCESS_ID
                , SEQ
                , CCN
                , ITEM
                , REVISION
                , ITEM_DESC
                , LVL
                , REQUIRED_QTY
                , UM
                , TARGET_UNIT_PRICE
                , ACT_BUY_UNIT_PRICE
                , TARGET_AMT
                , ACT_BUY_AMT
                , AMT_DIFF
              )
      VALUES  (
                  p_process_id
                , v.SEQ
                , p_ccn
                , p_item
                , p_revision
                , v.ITEM_DESC
                , p_lvl
                , v.REQUIRED_QTY
                , v.STOCK_UM
                , v.TARGET_UNIT_PRICE
                , v.ACT_BUY_UNIT_PRICE
                , v.TARGET_AMT
                , v.ACT_BUY_AMT
                , v.TARGET_AMT - v.ACT_BUY_AMT
              );
    -- 実行中プロシジャ名を復元
    g_active_proc := v_save_active_proc;
    RETURN;
  END pr_set_item_info;

END C_F0907Q;
/
