CREATE OR REPLACE PACKAGE GLOVIA.C_F1199Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 会計連携用共通処理
  概要   :
  名前   : C_F1199Q
  履歴   :
    2015-04-01  FW)AKISADA  新規作成  V1.000
*******************************************************************************/

  -- 消費税率取得
  FUNCTION fn_get_vatrate(
      p_ccn                 IN VARCHAR2
    , p_vat                 IN VARCHAR2
    , p_vat_eff_beg_date    IN DATE
    ) RETURN NUMBER;

  -- 標準原価取得(COST_ITM)
  FUNCTION fn_get_cost_costitm(
      p_ccn                 IN VARCHAR2
    , p_item                IN VARCHAR2
    , p_revision            IN VARCHAR2
    , p_switch_date         IN DATE
    ) RETURN NUMBER;

  -- 標準原価取得(F103)
  FUNCTION fn_get_cost_f103(
      p_ccn                 IN VARCHAR2
    , p_item                IN VARCHAR2
    , p_revision            IN VARCHAR2
    , p_switch_date         IN DATE
    , p_column_no           IN NUMBER
    ) RETURN NUMBER;

  -- [会計連携仕訳情報]追加
  PROCEDURE pr_add_w501d(
      p_program_name IN VARCHAR2
    , p_w501d        IN c_w501d%ROWTYPE
    );

  -- [会計連携中間ワーク]追加
  PROCEDURE pr_add_w502d(
      p_program_name IN VARCHAR2
    , p_w502d        IN c_w502d%ROWTYPE
    );


  -- 実行中プロシージャ名
  g_active_proc         CHAR(30);

END C_F1199Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_F1199Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_messageid_start          CONSTANT VARCHAR2(5) := 'X001I'; -- 処理開始
  c_messageid_normal_end     CONSTANT VARCHAR2(5) := 'X002I'; -- 正常終了
  c_messageid_abort_end      CONSTANT VARCHAR2(5) := 'X009E'; -- 異常終了
  c_messageid_syserr         CONSTANT VARCHAR2(5) := 'X999E'; -- システムエラー
  c_messageid_freemsg        CONSTANT VARCHAR2(5) := 'X000I'; -- フリーメッセージ用

  -- 会計連携仕訳情報追加エラー
  c_messageid_E0199         CONSTANT VARCHAR2(5) := 'E0199';
  c_message_E0199           CONSTANT VARCHAR2(100) := '会計連携仕訳情報[C_W501D]の登録でエラーが発生しました。';

  -- 会計連携仕訳情報登録
  c_messageid_E0264         CONSTANT VARCHAR2(5) := 'E0264';
  c_message_E0264           CONSTANT VARCHAR2(100) := '会計連携中間ワーク[C_W502D]の登録でエラーが発生しました。';

/*******************************************************************************
  タイプ : ファンクション
  機能   : 消費税率取得
  概要   : 消費税率を取得する。
  名前   : fn_get_vatrate
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_vat              : IN  消費税種類
    p_vat_eff_beg_date : IN  適用日
*******************************************************************************/
FUNCTION fn_get_vatrate(
      p_ccn                 IN VARCHAR2
    , p_vat                 IN VARCHAR2
    , p_vat_eff_beg_date    IN DATE
  ) RETURN NUMBER
IS
  v_vat_amt                 NUMBER(7,4);
BEGIN

  -- 初期処理
  v_vat_amt := 0;

  -- 消費税を取得する
  SELECT rate.amt1
    INTO v_vat_amt
    FROM ( SELECT ROW_NUMBER() OVER (ORDER BY vat_eff_beg_date DESC) no
                , amt1
             FROM vat_rate                   -- <消費税レートマスタ>
            WHERE ccn  = p_ccn
              AND vat  = p_vat
              AND vat_eff_beg_date <= p_vat_eff_beg_date
         ) rate
   WHERE rate.no <= 1
  ;

  RETURN NVL(v_vat_amt, 0);

EXCEPTION
  WHEN OTHERS THEN

  RETURN 0;

END fn_get_vatrate;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 標準原価取得(COST_ITM)
  概要   : 標準原価を品目原価マスタ,または品目原価履歴マスタより取得する。
  名前   : fn_get_cost_costitm
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_item             : IN  品目
    p_revision         : IN  改版番号
    p_switch_date      : IN  切替日
*******************************************************************************/
FUNCTION fn_get_cost_costitm(
    p_ccn                 IN VARCHAR2
  , p_item                IN VARCHAR2
  , p_revision            IN VARCHAR2
  , p_switch_date         IN DATE
  ) RETURN NUMBER
IS
  v_cnt                   NUMBER;
  v_bcr_type              VARCHAR(3);
  v_cost                  NUMBER(24,4);
BEGIN

  -- 標準原価履歴を検索
  SELECT COUNT(*)
    INTO v_cnt
    FROM c_f201d
   WHERE ccn         = p_ccn
     AND item        = p_item
     AND revision    = p_revision
     AND switch_date > p_switch_date
  ;

  IF v_cnt < 1 THEN
    -- 取得できない場合
    v_bcr_type := 'STD';
  -- 品目原価マスタより標準原価を取得する
    SELECT user_num3
      INTO v_cost
      FROM cost_itm
     WHERE ccn         = p_ccn
       AND item        = p_item
       AND revision    = p_revision
       AND bcr_type    = v_bcr_type
       AND bcr_alt     = ' '
    ;
  ELSE
    -- 取得できた場合
     -- 品目原価履歴マスタより標準原価を取得する
    SELECT std_price
      INTO v_cost
     FROM c_f201d d
     WHERE d.ccn        = p_ccn
       AND d.item       = p_item
       AND d.revision   = p_revision
       AND d.switch_date =
       ( SELECT MAX(f.switch_date)
           FROM c_f201d f
          WHERE f.ccn          = d.ccn
           and  f.item         = d.item
           and  f.revision     = d.revision
           and  f.switch_date <= p_switch_date
       )
    ;
  END IF;


  RETURN v_cost;

EXCEPTION
  WHEN OTHERS THEN

  RETURN NULL;

END fn_get_cost_costitm;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 標準原価取得(C_F103D)
  概要   : 標準原価を標準原価積上情報より取得する。
  名前   : fn_get_cost_f103
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_item             : IN  品目
    p_revision         : IN  改版番号
    p_switch_date      : IN  切替日
    p_column_no        : IN  項目番号
*******************************************************************************/
FUNCTION fn_get_cost_f103(
    p_ccn                 IN VARCHAR2
  , p_item                IN VARCHAR2
  , p_revision            IN VARCHAR2
  , p_switch_date         IN DATE
  , p_column_no           IN NUMBER
  ) RETURN NUMBER
IS
  v_cnt                   NUMBER;
  v_bcr_type              VARCHAR(3);
  v_f103                  C_F103D%ROWTYPE;
  v_cost                  NUMBER(18,7);
BEGIN

  -- 標準原価積上情報に処理日以降のデータがいるか検索
  SELECT COUNT(*)
    INTO v_cnt
    FROM c_f103d
   WHERE ccn         = p_ccn
     AND bcr_type    = 'STD'
     AND item        = p_item
     AND revision    = p_revision
     AND cost_asof   > p_switch_date
  ;

  IF v_cnt < 1 THEN
    -- 取得できない場合
    v_bcr_type := 'STD';
  ELSE
    -- 取得できた場合
    v_bcr_type := 'PRV';
  END IF;

  -- 標準原価積上情報より標準原価を取得する
  SELECT *
    INTO v_f103
    FROM c_f103d
   WHERE ccn         = p_ccn
     AND bcr_type    = v_bcr_type
     AND item        = p_item
     AND revision    = p_revision
     AND bcr_alt     = ' '
  ;

  v_cost := NULL;

  -- 指定された項目番号の原価を返却する
  IF p_column_no = 1 THEN
    v_cost := v_f103.sum_va_cost1;
  ELSIF p_column_no = 4 THEN
    v_cost := v_f103.sum_va_cost4;
  ELSIF p_column_no = 12 THEN
    v_cost := v_f103.sum_va_cost12;
  ELSIF p_column_no = 20 THEN
    v_cost := v_f103.sum_va_cost20;
  END IF;

  RETURN v_cost;

EXCEPTION
  WHEN OTHERS THEN

  RETURN NULL;

END fn_get_cost_f103;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : [会計連携仕訳情報] を追加
  概要   : [会計連携仕訳情報] を１レコード追加する。
  名前   : pr_add_w501d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_w501d : IN  [会計連携仕訳情報] レコード
*******************************************************************************/
PROCEDURE pr_add_w501d(
    p_program_name  IN VARCHAR2
  , p_w501d         IN c_w501d%ROWTYPE
  )
IS
  v_save_active_proc    CHAR(30);       -- 退避実行中プロシージャ名
  v_buffer              VARCHAR2(1024); -- 作業領域
BEGIN

  -- 実行中プロシージャ名を退避、設定
  g_active_proc := 'pr_add_w501d';

  -- [会計連携仕訳情報] に１レコード追加
  INSERT INTO c_w501d
    ( create_date                         -- 作成日
    , output_type                         -- ファイル出力単位区分
    , journal_type                        -- 仕訳パターン区分
    , input_no                            -- 入力番号
    , input_sys_type                      -- 入力システム区分
    , ccn                                 -- 会社コード
    , journal_date                        -- 伝票日付
    , journal_note                        -- 伝票備考
    , line_no                             -- 行番号
    , account_type                        -- 伝票明細貸借区分
    , account_code                        -- 勘定科目コード
    , department                          -- 会計部門コード
    , detail                              -- 細目コード
    , summary_extend_1                    -- 集計拡張コード１
    , search_extend_1                     -- 検索拡張コード１
    , search_extend_2                     -- 検索拡張コード２
    , search_extend_3                     -- 検索拡張コード３
    , search_extend_4                     -- 検索拡張コード４
    , search_extend_5                     -- 検索拡張コード５
    , vendor                              -- 取引先コード
    , segment_code                        -- セグメントコード
    , payee_vendor                        -- 請求支払先コード
    , currency_type                       -- 取引通貨コード
    , currency_rate                       -- 取引通貨レート
    , vat_type                            -- 消費税区分コード
    , vat_rate_type                       -- 消費税率区分
    , func_currency                       -- 機能通貨発生金額
    , tran_currency                       -- 取引通貨発生金額
    , ref_vat_amt                         -- 参考消費税金額
    , tax_type                            -- 課税区分
    , remark                              -- 文字摘要
    , contract_no                         -- 契約番号
    , output_flag                         -- ファイル出力フラグ
    , output_date                         -- ファイル出力日時
    , user_alpha1                         -- ユーザ英字１
    , user_alpha2                         -- ユーザ英字２
    , user_alpha3                         -- ユーザ英字３
    , user_num1                           -- ユーザ数字１
    , user_num2                           -- ユーザ数字２
    , user_num3                           -- ユーザ数字３
    , user_date                           -- ユーザ日付
    , user_time                           -- ユーザ時間
    , lock_date                           -- タイムスタンプ日付
    , lock_time                           -- タイムスタンプ時刻
    , insert_dtm                          -- データ登録日時
    , insert_program                      -- データ登録元プログラム
    , insert_id                           -- データ登録元リソース
    , update_dtm                          -- データ更新日時
    , update_program                      -- データ更新元プログラム
    , update_id                           -- データ更新元リソース
    )
  VALUES
    ( p_w501d.create_date                 -- 作成日
    , p_w501d.output_type                 -- ファイル出力単位区分
    , p_w501d.journal_type                -- 仕訳パターン区分
    , p_w501d.input_no                    -- 入力番号
    , p_w501d.input_sys_type              -- 入力システム区分
    , p_w501d.ccn                         -- 会社コード
    , p_w501d.journal_date                -- 伝票日付
    , p_w501d.journal_note                -- 伝票備考
    , p_w501d.line_no                     -- 行番号
    , p_w501d.account_type                -- 伝票明細貸借区分
    , p_w501d.account_code                -- 勘定科目コード
    , p_w501d.department                  -- 会計部門コード
    , p_w501d.detail                      -- 細目コード
    , p_w501d.summary_extend_1            -- 集計拡張コード１
    , NVL(p_w501d.search_extend_1, ' ')   -- 検索拡張コード１
    , NVL(p_w501d.search_extend_2, ' ')   -- 検索拡張コード２
    , NVL(p_w501d.search_extend_3, ' ')   -- 検索拡張コード３
    , NVL(p_w501d.search_extend_4, ' ')   -- 検索拡張コード４
    , NVL(p_w501d.search_extend_5, ' ')   -- 検索拡張コード５
    , p_w501d.vendor                      -- 取引先コード
    , p_w501d.segment_code                -- セグメントコード
    , p_w501d.payee_vendor                -- 請求支払先コード
    , p_w501d.currency_type               -- 取引通貨コード
    , p_w501d.currency_rate               -- 取引通貨レート
    , p_w501d.vat_type                    -- 消費税区分コード
    , p_w501d.vat_rate_type               -- 消費税率区分
    , p_w501d.func_currency               -- 機能通貨発生金額
    , p_w501d.tran_currency               -- 取引通貨発生金額
    , p_w501d.ref_vat_amt                 -- 参考消費税金額
    , p_w501d.tax_type                    -- 課税区分
    , p_w501d.remark                      -- 文字摘要
    , p_w501d.contract_no                 -- 契約番号
    , p_w501d.output_flag                 -- ファイル出力フラグ
    , p_w501d.output_date                 -- ファイル出力日時
    , p_w501d.user_alpha1                 -- ユーザ英字１
    , p_w501d.user_alpha2                 -- ユーザ英字２
    , p_w501d.user_alpha3                 -- ユーザ英字３
    , p_w501d.user_num1                   -- ユーザ数字１
    , p_w501d.user_num2                   -- ユーザ数字２
    , p_w501d.user_num3                   -- ユーザ数字３
    , p_w501d.user_date                   -- ユーザ日付
    , p_w501d.user_time                   -- ユーザ時間
    , p_w501d.lock_date                   -- タイムスタンプ日付
    , p_w501d.lock_time                   -- タイムスタンプ時刻
    , p_w501d.insert_dtm                  -- データ登録日時
    , p_w501d.insert_program              -- データ登録元プログラム
    , p_w501d.insert_id                   -- データ登録元リソース
    , p_w501d.update_dtm                  -- データ更新日時
    , p_w501d.update_program              -- データ更新元プログラム
    , p_w501d.update_id                   -- データ更新元リソース
  );

  RETURN;

EXCEPTION

  WHEN OTHERS THEN
    -- インサート時のエラーログを出力
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_E0199, c_message_E0199);
    v_buffer := 'ファイル出力単位区分：' || p_w501d.output_type;
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '仕訳パターン区分：' || p_w501d.journal_type;
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '入力番号：' || p_w501d.input_no;
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '伝票日付：' || p_w501d.journal_date;
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '行番号：' || TO_CHAR( p_w501d.line_no);
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '伝票明細貸借区分：' || p_w501d.account_type;
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_freemsg, v_buffer);

    RAISE;

END pr_add_w501d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [会計連携中間ワーク] を追加
  概要   : [会計連携中間ワーク] を１レコード追加する。
  名前   : pr_add_w502d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_program_name : IN  プログラム名
    p_w502d        : IN  [会計連携中間ワーク] レコード
*******************************************************************************/
PROCEDURE pr_add_w502d(
    p_program_name  IN VARCHAR2
  , p_w502d         IN c_w502d%ROWTYPE
  )
IS
  v_buffer              VARCHAR2(1024); -- 作業領域
BEGIN

  -- 実行中プロシージャ名を退避、設定
  g_active_proc := 'pr_add_w502d';

  -- [会計連携中間ワーク] に１レコード追加
  INSERT INTO c_w502d
    ( ym                                  -- 年月
    , data_type                           -- データ種別
    , source_table                        -- 取得元
    , make                                -- 内作
    , ccn                                 -- 会社コード
    , area_budget_group                   -- 地区
    , budget_group                        -- 予算単位
    , xfer_budget_group                   -- 相手予算単位
    , mas_loc                             -- マスターロケーション
    , location                            -- ロケーション
    , bin                                 -- 棚
    , item                                -- 品目
    , revision                            -- 版数
    , reason                              -- 理由
    , in_out_code                         -- 入出庫コード
    , project_cd                          -- プロジェクトコード
    , xfer_project_cd                     -- 相手先プロジェクトコード
    , rec_iss_no                          -- 入出庫履歴
    , move_tkt_num                        -- 移動チケット番号
    , function_                           -- 工程
    , quantity                            -- 数量
    , cost1                               -- 標準原価
    , cost2                               -- 標準原価（労務費）
    , cost3                               -- 標準原価（間接費）
    , currency1                           -- 金額
    , currency2                           -- 金額（労務費）
    , currency3                           -- 金額（間接費）
    , user_alpha1                         -- ユーザ英字１
    , user_alpha2                         -- ユーザ英字２
    , user_alpha3                         -- ユーザ英字３
    , user_num1                           -- ユーザ数字１
    , user_num2                           -- ユーザ数字２
    , user_num3                           -- ユーザ数字３
    , user_date                           -- ユーザ日付
    , user_time                           -- ユーザ時間
    , lock_date                           -- タイムスタンプ日付
    , lock_time                           -- タイムスタンプ時刻
    , insert_dtm                          -- データ登録日時
    , insert_program                      -- データ登録元プログラム
    , insert_id                           -- データ登録元リソース
    , update_dtm                          -- データ更新日時
    , update_program                      -- データ更新元プログラム
    , update_id                           -- データ更新元リソース
    )
  VALUES
    ( p_w502d.ym                          -- 年月
    , p_w502d.data_type                   -- データ種別
    , p_w502d.source_table                -- 取得元
    , p_w502d.make                        -- 内作
    , p_w502d.ccn                         -- 会社コード
    , p_w502d.area_budget_group           -- 地区
    , p_w502d.budget_group                -- 予算単位
    , p_w502d.xfer_budget_group           -- 相手予算単位
    , p_w502d.mas_loc                     -- マスターロケーション
    , p_w502d.location                    -- ロケーション
    , p_w502d.bin                         -- 棚
    , p_w502d.item                        -- 品目
    , p_w502d.revision                    -- 版数
    , p_w502d.reason                      -- 理由
    , p_w502d.in_out_code                 -- 入出庫コード
    , p_w502d.project_cd                  -- プロジェクトコード
    , p_w502d.xfer_project_cd             -- 相手先プロジェクトコード
    , p_w502d.rec_iss_no                  -- 入出庫履歴
    , p_w502d.move_tkt_num                -- 移動チケット番号
    , p_w502d.function_                   -- 工程
    , p_w502d.quantity                    -- 数量
    , p_w502d.cost1                       -- 標準原価
    , p_w502d.cost2                       -- 標準原価（労務費）
    , p_w502d.cost3                       -- 標準原価（間接費）
    , p_w502d.currency1                   -- 金額
    , p_w502d.currency2                   -- 金額（労務費）
    , p_w502d.currency3                   -- 金額（間接費）
    , p_w502d.user_alpha1                 -- ユーザ英字１
    , p_w502d.user_alpha2                 -- ユーザ英字２
    , p_w502d.user_alpha3                 -- ユーザ英字３
    , p_w502d.user_num1                   -- ユーザ数字１
    , p_w502d.user_num2                   -- ユーザ数字２
    , p_w502d.user_num3                   -- ユーザ数字３
    , p_w502d.user_date                   -- ユーザ日付
    , p_w502d.user_time                   -- ユーザ時間
    , p_w502d.lock_date                   -- タイムスタンプ日付
    , p_w502d.lock_time                   -- タイムスタンプ時刻
    , p_w502d.insert_dtm                  -- データ登録日時
    , p_w502d.insert_program              -- データ登録元プログラム
    , p_w502d.insert_id                   -- データ登録元リソース
    , p_w502d.update_dtm                  -- データ更新日時
    , p_w502d.update_program              -- データ更新元プログラム
    , p_w502d.update_id                   -- データ更新元リソース
  );

  RETURN;


EXCEPTION

  WHEN OTHERS THEN
    -- インサート時のエラーログを出力
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_E0264, c_message_E0264);

    v_buffer := '年月：' || p_w502d.ym;
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := 'データ種別：' || p_w502d.data_type;
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '取得元：' || p_w502d.source_table;
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '内作：' || p_w502d.make;
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '会社コード：' || p_w502d.ccn;
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '地区：' || p_w502d.area_budget_group;
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '予算単位：' || p_w502d.budget_group;
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '相手予算単位：' || p_w502d.xfer_budget_group;
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := 'マスターロケーション：' || p_w502d.mas_loc;
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := 'ロケーション：' || p_w502d.location;
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '棚：' || p_w502d.bin;
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '品目：' || p_w502d.item;
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '版数：' || p_w502d.revision;
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '理由：' || p_w502d.reason;
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '入出庫コード：' || TO_CHAR(p_w502d.in_out_code);
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := 'プロジェクトコード：' || p_w502d.project_cd;
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '相手先プロジェクトコード：' || p_w502d.xfer_project_cd;
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '入出庫履歴：' || p_w502d.rec_iss_no;
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '移動チケット番号：' || p_w502d.move_tkt_num;
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '工程：' || p_w502d.function_;
    C_X9141Q.pr_writelog(p_program_name, g_active_proc, c_messageid_freemsg, v_buffer);

    RAISE;

END pr_add_w502d;


END C_F1199Q;
/
