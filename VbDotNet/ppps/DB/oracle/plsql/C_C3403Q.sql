CREATE OR REPLACE PACKAGE GLOVIA.C_C3403Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 振替依頼データ変換
  概要   : W/Fが用意した[振替依頼情報IF]から仕掛品のデータを抽出し、入庫・出庫・
           移動処理を行う（[理論在庫]を更新し、[peve入出庫履歴]を追加する）。
           [振替依頼情報IF]から材料のデータを抽出し、[材料受入・出庫・移動TKIF]
           を生成する。また、[材料受入・出庫・移動TKIF]から[振替依頼情報IF]に
           処理結果コードを設定する。
  名前   : C_C3403Q
  履歴   :
    2015-02-03  FW)ISHIGURO  新規作成  V1.001
    2015-03-11  FW)ISHIGURO  修正      V1.002
     － 理由コード体系の仕様変更に対応（振替取消を理由コード='[SB]2%'の購買数<0
        で表現。このとき、理由コードの2桁目を「2」から「1」に置き換える）
    2015-03-13  FW)ISHIGURO  修正      V1.003
     1) 伝票番号、入出庫履歴No.が未設定時、を当プログラム内で取得し、
        [振替依頼情報IF]に設定する。
     2) 処理日時、振替連携日時は、処理結果コードが決定した時点で値を設定する。
    2015-03-24  FW)ISHIGURO  修正      V1.004
     － 材料振替依頼データ変換のとき、振替ID（20桁）をユーザ英字２(1,10)ではなく、
        データ登録元リソースに設定するように変更する。
    2015-03-25  FW)ISHIGURO  修正      V1.005
     1) 仕掛品振替依頼データ変換のとき、理由コードが移動（S4%）で、数量が負値の
        場合に、移動元・先を入れ替えて[理論在庫]に設定する。
     2) 材料振替依頼データ変換のとき、理由コードが移動（B4%）で、数量が負値の
        場合に、移動元・先を入れ替えて[振替依頼情報IF]に設定する。
    2015-10-09  cr)iwase  修正      V1.006
     1) 仕掛品振替依頼データ変換のとき、数量が０のデータを処理しないようにする。
     2) 材料振替依頼データ変換のとき、数量が０のデータを処理しないようにする。
    2015-11-25  FW)Shige  修正      V1.007
     1) 振替移動（仕掛品、材料）の振替依頼データの場合、移動元／先が同じデータ
        を処理しないようにする。
     2) V1.006で行った数量＝０を読み飛ばす簡易対応をV1.007の対応に合わせて、
        処理結果コード、プロセスIDも更新する様に修正する。
*******************************************************************************/

  -- 仕掛品振替依頼データ処理
  PROCEDURE pr_update_e215d_for_wip(
    p_process_id  IN  c_v604d.process_id%TYPE,
    p_user_id     IN  c_v604d.update_id%TYPE,
    p_program_id  IN  c_v604d.update_program%TYPE,
    p_ccn         IN  c_v604d.ccn%TYPE,
    p_res_code    OUT NUMBER,
    p_ok_count    OUT NUMBER,
    p_ng_count    OUT NUMBER);

  -- 材料振替依頼データ変換
  PROCEDURE pr_make_v604d_for_mat(
    p_process_id  IN  c_v604d.process_id%TYPE,
    p_user_id     IN  c_v604d.update_id%TYPE,
    p_program_id  IN  c_v604d.update_program%TYPE,
    p_ccn         IN  c_v604d.ccn%TYPE,
    p_res_code    OUT NUMBER,
    p_ok_count    OUT NUMBER,
    p_ng_count    OUT NUMBER);

  -- 材料振替依頼情報IF処理結果コード設定
  PROCEDURE pr_set_res_code(
    p_process_id  IN  c_v604d.process_id%TYPE,
    p_user_id     IN  c_c220d.update_id%TYPE,
    p_program_id  IN  c_c220d.update_program%TYPE,
    p_ok_count    OUT NUMBER,
    p_ng_count    OUT NUMBER);

END C_C3403Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_C3403Q AS

  -- グローバル定数
  c_program_name              CONSTANT VARCHAR2(8) := 'C_C3403Q';
  c_res_code_ok               CONSTANT NUMBER(1) := 0;            -- 処理結果：正常終了
  c_res_code_no_data          CONSTANT NUMBER(1) := 1;            -- 処理結果：処理対象データなし
  c_res_code_error            CONSTANT NUMBER(1) := 2;            -- 処理結果：異常終了
  c_glovia_null_string        CONSTANT VARCHAR2(1) := ' ';        -- 空値（Glovia.com仕様）
  c_glovia_null_number        CONSTANT NUMBER := 0.0;             -- 空値（Glovia.com仕様）
  c_glovia_yes                CONSTANT VARCHAR2(1) := 'Y';        -- YES（Glovia.com仕様）
  c_glovia_no                 CONSTANT VARCHAR2(1) := ' ';        -- NO（Glovia.com仕様）
  c_mas_loc_all               CONSTANT VARCHAR2(3) := 'ALL';      -- マスタLOC：全社
  c_code_key1_peve_project    CONSTANT VARCHAR2(12) := 'PEVE_PROJECT';
                                                                  -- PEVEプロジェクトコード
  c_reason_code_wip           CONSTANT VARCHAR2(4) := 'S%';       -- 仕掛品系理由コード
  c_reason_code_mat           CONSTANT VARCHAR2(4) := 'B%';       -- 材料系理由コード
  c_in_out_code_receipt       CONSTANT NUMBER(2) := 1;            -- 入出庫：受入（入庫）
  c_in_out_code_transfer      CONSTANT NUMBER(2) := 3;            -- 入出庫：移動
  c_in_out_code_issue         CONSTANT NUMBER(2) := 4;            -- 入出庫：出庫
  c_proc_type_receipt         CONSTANT VARCHAR2(30) := 'RECEIPT'; -- 入出庫：受入（入庫）
  c_proc_type_transfer        CONSTANT VARCHAR2(30) := 'TRANSFER';-- 入出庫：移動
  c_proc_type_issue           CONSTANT VARCHAR2(30) := 'ISSUE';   -- 入出庫：出庫
  c_num_type_peve_order       CONSTANT VARCHAR2(30) := 'PEVE_ORDER_NUM';
                                                                  -- 番号種別：伝票番号
  c_msg_cd_normal_end         CONSTANT VARCHAR2(5) := 'I0002';    -- メッセージCD：正常終了
  c_msg_cd_reason_code_error  CONSTANT VARCHAR2(5) := 'E0266';    -- メッセージCD：理由コードエラー
  c_msg_cd_budget_group_error CONSTANT VARCHAR2(5) := 'E0052';    -- メッセージCD：予算単位エラー
  c_msg_cd_unit_conv_error    CONSTANT VARCHAR2(5) := 'E0047';    -- メッセージCD：単位変換エラー
  c_msg_cd_conv_error         CONSTANT VARCHAR2(5) := 'E0267';    -- メッセージCD：変換エラー
  c_v604d_seq_max             CONSTANT NUMBER(4) := 9999;         -- [C_v604D]seq最大値
  -- 2015-11-25 FW)Shige ADD-START Peve-037
  c_msg_cd_buy_qty_warning    CONSTANT VARCHAR2(5) := 'W0069';    -- メッセージCD：数量０警告
  c_msg_cd_loc_bin_warning    CONSTANT VARCHAR2(5) := 'E0102';    -- メッセージCD：同一移動元／先警告
  -- 2015-11-25 FW)Shige ADD-END

  -- グローバル変数定義
  g_active_proc     CHAR(30);                     -- 実行中プロシジャ名

  -- [理論在庫]更新
  PROCEDURE pr_update_e215d(p_e215d IN c_e215d%ROWTYPE);

  -- 振替依頼データエラー設定
  PROCEDURE pr_set_c220d_error(
    p_proc_id       IN  c_c220d.proc_id%TYPE,
    p_user_id       IN  c_c220d.update_id%TYPE,
    p_program_id    IN  c_c220d.update_program%TYPE,
    p_reason_code   IN  c_c220d.reason%TYPE,
    p_ng_count      OUT NUMBER);

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 仕掛品振替依頼データ処理
  概要   : ワークフローが用意した[振替依頼情報IF]から仕掛品のデータを取得し、
           [論理在庫]を更新する。その後、[振替依頼情報IF]に結果コードを設定する。
  名前   : pr_update_e215d_for_wip
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id : IN  プロセスID
    p_user_id    : IN  ユーザID
    p_program_id : IN  プログラムID
    p_ccn        : IN  会社コード
    p_res_code   : OUT 処理結果コード（0: 正常終了、1: データなし、2: 異常終了）
    p_ok_count   : OUT 正常件数
    p_ng_count   : OUT 異常件数
*******************************************************************************/
PROCEDURE pr_update_e215d_for_wip(
  p_process_id  IN  c_v604d.process_id%TYPE,
  p_user_id     IN  c_v604d.update_id%TYPE,
  p_program_id  IN  c_v604d.update_program%TYPE,
  p_ccn         IN  c_v604d.ccn%TYPE,
  p_res_code    OUT NUMBER,
  p_ok_count    OUT NUMBER,
  p_ng_count    OUT NUMBER)
IS

  -- 自律型トランザクションを定義
  PRAGMA AUTONOMOUS_TRANSACTION;

  -- [振替依頼情報IF]から仕掛品データを抽出するカーソル
  CURSOR cu_c220d IS
    SELECT c.transfer_id,
           c.transfer_seq,
           c.proc_type AS num_type,
           CASE
             WHEN c.reason LIKE 'S4%' THEN
               c_proc_type_transfer
             WHEN c.reason LIKE 'S2%' AND c.buy_qty > 0 THEN
               c_proc_type_issue
             WHEN c.reason LIKE 'S2%' AND c.buy_qty < 0 THEN
               c_proc_type_receipt
             ELSE
               c_glovia_null_string
           END AS proc_type,
           c.item,
           c.revision,
           c.mas_loc,
           c.location,
           c.bin,
           c.budget_group,
           c.posting_date,
           CASE
             WHEN c.reason LIKE 'S4%' THEN
               c.reason
             WHEN c.reason LIKE 'S2%' AND c.buy_qty > 0 THEN
               c.reason
             WHEN c.reason LIKE 'S2%' AND c.buy_qty < 0 THEN
               SUBSTR(c.reason, 1, 1) || '1' || SUBSTR(c.reason, 3)
             ELSE
               c_glovia_null_string
           END AS reason,
           CASE
             WHEN c.reason LIKE 'S4%' THEN
               c_in_out_code_transfer
             WHEN c.reason LIKE 'S2%' AND c.buy_qty > 0 THEN
               c_in_out_code_issue
             WHEN c.reason LIKE 'S2%' AND c.buy_qty < 0 THEN
               c_in_out_code_receipt
             ELSE
               0
           END AS in_out_code,
           i.stock_um,
           ABS(c.buy_qty) * C_X9110Q.fn_get_um_scalar(c.buy_um, i.stock_um, -1) AS stock_qty,
           c.buy_qty * C_X9110Q.fn_get_um_scalar(c.buy_um, i.stock_um, -1) AS raw_stock_qty,
           c.operator,
           c.peve_order_num,
           c.note,
           c.xfer_ccn,
           c.xfer_mas_loc,
           c.xfer_budget_group,
           c.xfer_location,
           c.xfer_bin,
           c.buy_um,
           ABS(c.buy_qty) AS buy_qty,
           c.rec_iss_no,
           CASE
             WHEN NOT REGEXP_LIKE (c.reason, '^S[24]') THEN
               -- 理由コードエラーの場合
               c_msg_cd_reason_code_error
             WHEN  NOT EXISTS (
                     SELECT *
                       FROM c_x113d x
                      WHERE x.ccn          = c.ccn
                        AND x.budget_group = c.budget_group )
               OR  ( NVL(c.xfer_budget_group, c_glovia_null_string) != c_glovia_null_string
                 AND NOT EXISTS (
                       SELECT *
                         FROM c_x113d x2
                        WHERE x2.ccn          = c.xfer_ccn
                          AND x2.budget_group = c.xfer_budget_group ) )
             THEN
               -- 予算単位エラーの場合
               c_msg_cd_budget_group_error
             WHEN C_X9110Q.fn_get_um_scalar(c.buy_um, i.stock_um, -1) = -1 THEN
               -- 単位換算エラーの場合
               c_msg_cd_unit_conv_error
             ELSE
               -- 正常の場合（■ここは材料と異なる）
               c_msg_cd_normal_end
           END AS res_code,
           NVL((
             SELECT SUBSTR(x3.code_key2, 1, 5)
               FROM c_x107d x3
              WHERE x3.ccn       = p_ccn
                AND x3.mas_loc   = c_mas_loc_all
                AND x3.code_key1 = c_code_key1_peve_project
                AND x3.characters_short1 = c.project_cd
                AND ROWNUM = 1),
             c.project_cd) AS project_cd,
           NVL((
             SELECT SUBSTR(x4.code_key2, 1, 5)
               FROM c_x107d x4
              WHERE x4.ccn       = p_ccn
                AND x4.mas_loc   = c_mas_loc_all
                AND x4.code_key1 = c_code_key1_peve_project
                AND x4.characters_short1 = c.xfer_project_cd
                AND ROWNUM = 1),
             c.xfer_project_cd) AS xfer_project_cd,
             c.xfer_approval_no
      FROM c_c220d c
     INNER JOIN item_ccn i
        ON i.ccn      = c.ccn
       AND i.item     = c.item
       AND i.revision = c.revision
     WHERE c.proc_date IS NULL  -- 処理日時が空のエントリが対象
       AND c.reason LIKE c_reason_code_wip
       -- 2015-10-09 cr) iwase MOD-START
       -- 2015-11-25 FW)Shige DEL-START Peve-037
       -- AND c.buy_qty <> 0
       -- 2015-11-25 FW)Shige DEL-ENDT
       -- 2015-10-09 cr) iwase MOD-END
       AND ROWNUM <= c_v604d_seq_max
     ORDER BY c.transfer_id ASC,
              TO_NUMBER(c.transfer_seq) ASC;

  v_e215d           c_e215d%ROWTYPE;
  v_budget_group    c_c220d.budget_group%TYPE;
  v_res_code        c_c220d.res_code%TYPE;
  v_ret_code        NUMBER;
  v_peve_order_num  c_c206d.peve_order_num%TYPE;
  v_rec_iss_no      c_c206d.rec_iss_no%TYPE;
  v_c220d_rvsxfer   cu_c220d%ROWTYPE;             -- 逆方向移動用

  -- 内部プロシジャ： [peve入出庫履歴]追加
  PROCEDURE ipr_add_c206d(
    q_c220d           IN  cu_c220d%ROWTYPE,
    q_peve_order_num  IN  c_c206d.peve_order_num%TYPE,
    q_rec_iss_no      IN  c_c206d.rec_iss_no%TYPE)
  IS

    x_save_active_proc  CHAR(30);                   -- 実行中プロシジャ名

  BEGIN

    -- 実行中プロシジャ名を退避、設定
    x_save_active_proc := g_active_proc;
    g_active_proc := 'ipr_add_c206d';

    -- [peve入出庫履歴]を追加
    INSERT
      INTO c_c206d (
           ccn,                    -- 会社コード
           mas_loc,                -- マスタLOC
           rec_iss_no,             -- 入出庫履歴No
           move_tkt_num,           -- 移動チケット番号
           item,                   -- 品番
           revision,               -- 版数
           location,               -- ロケーション
           bin,                    -- 棚
           budget_group,           -- 予算単位
           posting_date,           -- 入出庫日付
           reason,                 -- 理由
           in_out_code,            -- 入出庫コード
           stock_um,               -- 在庫単位
           stock_qty,              -- 入出庫数
           buy_um,                 -- 購買単位
           buy_qty,                -- 購買単位入出庫数
           operator,               -- 入出庫担当
           xfer_ccn,               -- 相手先会社コード
           xfer_mas_loc,           -- 相手先マスタLOC
           xfer_location,          -- 相手先ロケーション
           xfer_bin,               -- 相手先棚
           xfer_budget_group,      -- 相手先予算単位
           vendor,                 -- 仕入先
           pur_loc,                -- 購買ロケーション
           peve_order_num,         -- 伝票番号
           issue_report_flg,       -- 出庫明細書対象フラグ
           note,                   -- 備考
           project_cd,             -- プロジェクトコード
           xfer_project_cd,        -- 相手先プロジェクトコード
           user_alpha1,            -- ユーザ英字１
           user_alpha3,            -- ユーザ英字３
           lock_date,              -- タイムスタンプ日付
           lock_time,              -- タイムスタンプ時刻
           insert_dtm,             -- データ登録日時
           insert_program,         -- データ登録元プログラム
           insert_id,              -- データ登録元リソース
           update_dtm,             -- データ更新日時
           update_program,         -- データ更新元プログラム
           update_id)              -- データ更新元リソース
    VALUES (
           p_ccn,
           q_c220d.mas_loc,
           q_rec_iss_no,
           LPAD('0', 20, c_glovia_null_string),         -- move_tkt_num
           q_c220d.item,
           q_c220d.revision,
           q_c220d.location,
           q_c220d.bin,
           q_c220d.budget_group,
           q_c220d.posting_date,
           q_c220d.reason,
           q_c220d.in_out_code,
           q_c220d.stock_um,
           q_c220d.stock_qty,
           q_c220d.buy_um,
           q_c220d.buy_qty,
           q_c220d.operator,
           q_c220d.xfer_ccn,
           q_c220d.xfer_mas_loc,
           q_c220d.xfer_location,
           q_c220d.xfer_bin,
           q_c220d.xfer_budget_group,
           c_glovia_null_string,                        -- vendor
           c_glovia_null_string,                        -- pur_loc
           q_peve_order_num,
           c_glovia_null_string,                        -- issue_report_flg
           q_c220d.note,
           q_c220d.project_cd,
           q_c220d.xfer_project_cd,
           LPAD(c_glovia_yes, 2, c_glovia_null_string), -- user_alpha1（振替W/F連携フラグ）
           q_c220d.xfer_approval_no,                    -- user_alpha3（相手先決裁番号）
           TRUNC(SYSDATE),                              -- タイムスタンプ日付
           TO_CHAR(SYSDATE, 'HH24MISS'),                -- タイムスタンプ時刻
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),   -- データ登録日時
           p_program_id,                                -- データ登録元プログラム
           p_user_id,                                   -- データ登録元リソース
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),   -- データ更新日時
           p_program_id,                                -- データ更新元プログラム
           p_user_id);                                  -- データ更新元リソース

    g_active_proc := x_save_active_proc;
    RETURN;

  END ipr_add_c206d;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  g_active_proc := 'pr_update_e215d_for_wip';

  -- デフォールトの処理結果コードとしてデータなしを設定
  p_res_code := c_res_code_no_data;
  p_ok_count := 0;
  p_ng_count := 0;

  -- [振替依頼情報IF]から仕掛品データを抽出
  FOR rec IN cu_c220d LOOP

    -- 2015-11-25 FW)Shige ADD-START Peve-037
    -- 数量が0の場合、または、移動で移動元／先が同じ場合、読み飛ばし（処理対象外）する
    IF rec.buy_qty = 0 OR
       ((rec.in_out_code = c_in_out_code_transfer) AND
        (p_ccn = rec.xfer_ccn AND rec.mas_loc = rec.xfer_mas_loc AND rec.location = rec.xfer_location AND rec.bin = rec.xfer_bin)) THEN

       -- 処理結果コード
       IF rec.buy_qty = 0 THEN
          v_res_code := c_msg_cd_buy_qty_warning;
       ELSE
          v_res_code := c_msg_cd_loc_bin_warning;
       END IF;

       -- [振替依頼情報IF]を更新（処理結果コード、プロセスID）
       -- ※ 処理日時、振替連携日時以外
       UPDATE c_c220d c
          SET res_code       = v_res_code,
              proc_id        = p_process_id,
              proc_date      = SYSDATE,
              lock_date      = TRUNC(SYSDATE),
              lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
              update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
              update_program = p_program_id,
              update_id      = p_user_id
        WHERE c.ccn          = p_ccn
          AND c.transfer_id  = rec.transfer_id
          AND c.transfer_seq = rec.transfer_seq;
    ELSE
    -- 2015-11-25 FW)Shige ADD-END

    -- 抽出データを退避（[理論在庫]分）
    v_e215d.ccn            := p_ccn;
    v_e215d.stock_ym       := TO_CHAR(rec.posting_date, 'YYYYMM');
    v_e215d.item           := rec.item;
    v_e215d.revision       := rec.revision;
    v_e215d.update_program := p_program_id;
    v_e215d.update_id      := p_user_id;

    -- 抽出時処理結果コードを設定
    v_res_code := rec.res_code;

    -- 伝票番号の初期値を設定
    IF RTRIM(rec.peve_order_num) IS NULL THEN
      -- 伝票番号未設定の場合

      v_peve_order_num := c_glovia_null_string;

    ELSE
    -- 伝票番号設定済の場合

      v_peve_order_num := rec.peve_order_num;

    END IF;

    -- 入出庫履歴No.の初期値を設定
    IF RTRIM(rec.rec_iss_no ) IS NULL THEN
      -- 入出庫履歴No.未設定の場合

      v_rec_iss_no := c_glovia_null_string;

    ELSE
      -- 入出庫履歴No.設定済の場合

      v_rec_iss_no := rec.rec_iss_no;

    END IF;

    IF v_res_code = c_msg_cd_normal_end THEN
      -- 正常レコードの場合

      IF RTRIM(rec.peve_order_num) IS NULL THEN
        -- 伝票番号未設定の場合

        -- 伝票番号を取得
        C_X9124Q.pr_get_peve_order_num(
          p_ccn            => p_ccn,
          p_mas_loc        => rec.mas_loc,
          p_num_type       => c_num_type_peve_order,
          p_ret_code       => v_ret_code,
          p_peve_order_num => v_peve_order_num,
          p_user_id        => p_user_id,
          p_program_id     => p_program_id);

        IF v_ret_code != C_X9124Q.c_ret_code_ok THEN
          -- 伝票番号取得失敗の場合

          p_ng_count := p_ng_count + 1;

          GOTO lb_upd_c220d;

        END IF;

      END IF;

      IF RTRIM(rec.rec_iss_no ) IS NULL THEN
        -- 入出庫履歴No.未設定の場合

        -- 入出庫履歴No.を取得
        C_X9123Q.pr_get_rec_iss_no(
          p_ccn             => p_ccn,
          p_mas_loc         => rec.mas_loc,
          p_num_type        => rec.num_type,
          p_peve_order_date => rec.posting_date,
          p_ret_code        => v_ret_code,
          p_rec_iss_no      => v_rec_iss_no,
          p_user_id         => p_user_id,
          p_program_id      => p_program_id);

        IF v_ret_code != C_X9123Q.c_ret_code_ok THEN
          -- 入出庫履歴No.取得失敗の場合

          p_ng_count := p_ng_count + 1;

          GOTO lb_upd_c220d;

        END IF;

      END IF;

      IF rec.in_out_code IN (c_in_out_code_issue, c_in_out_code_transfer) THEN
        -- 出庫または移動の場合

        v_e215d.budget_group := rec.budget_group;

        IF rec.in_out_code = c_in_out_code_issue THEN
          -- 出庫の場合

          v_e215d.qty := -(rec.stock_qty);

        ELSE
          -- 移動の場合

          v_e215d.qty := -(rec.raw_stock_qty);

        END IF;

        -- [理論在庫]を出庫系更新
        pr_update_e215d(v_e215d);

      END IF;

      IF rec.in_out_code IN (c_in_out_code_receipt, c_in_out_code_transfer) THEN
        -- 入庫または移動の場合

        IF rec.in_out_code = c_in_out_code_receipt THEN
          -- 入庫の場合

          v_e215d.budget_group := rec.budget_group;
          v_e215d.qty          := rec.stock_qty;

        ELSE
          -- 移動の場合

          v_e215d.budget_group := rec.xfer_budget_group;
          v_e215d.qty          := rec.raw_stock_qty;

        END IF;

        -- [理論在庫]を入庫系更新
        pr_update_e215d(v_e215d);

      END IF;

      -- [peve入出庫履歴]を追加
      IF rec.proc_type = c_proc_type_transfer AND rec.raw_stock_qty < 0 THEN
        -- 移動で数量が負値の場合

        -- 移動元・先を逆転して設定
        v_c220d_rvsxfer.mas_loc           := rec.xfer_mas_loc;
        v_c220d_rvsxfer.item              := rec.item;
        v_c220d_rvsxfer.revision          := rec.revision;
        v_c220d_rvsxfer.location          := rec.xfer_location;
        v_c220d_rvsxfer.bin               := rec.xfer_bin;
        v_c220d_rvsxfer.budget_group      := rec.xfer_budget_group;
        v_c220d_rvsxfer.posting_date      := rec.posting_date;
        v_c220d_rvsxfer.reason            := rec.reason;
        v_c220d_rvsxfer.in_out_code       := rec.in_out_code;
        v_c220d_rvsxfer.stock_um          := rec.stock_um;
        v_c220d_rvsxfer.stock_qty         := rec.stock_qty;
        v_c220d_rvsxfer.buy_um            := rec.buy_um;
        v_c220d_rvsxfer.buy_qty           := rec.buy_qty;
        v_c220d_rvsxfer.operator          := rec.operator;
        v_c220d_rvsxfer.xfer_ccn          := rec.xfer_ccn;
        v_c220d_rvsxfer.xfer_mas_loc      := rec.mas_loc;
        v_c220d_rvsxfer.xfer_location     := rec.location;
        v_c220d_rvsxfer.xfer_bin          := rec.bin;
        v_c220d_rvsxfer.xfer_budget_group := rec.budget_group;
        v_c220d_rvsxfer.note              := rec.note;
        v_c220d_rvsxfer.project_cd        := rec.xfer_project_cd;
        v_c220d_rvsxfer.xfer_project_cd   := rec.project_cd;
        v_c220d_rvsxfer.xfer_approval_no  := rec.xfer_approval_no;

        ipr_add_c206d(v_c220d_rvsxfer, v_peve_order_num, v_rec_iss_no);

      ELSE
        -- 移動でないか、移動で数量が正値の場合

        ipr_add_c206d(rec, v_peve_order_num, v_rec_iss_no);

      END IF;

      p_ok_count := p_ok_count + 1;

    ELSE
      -- 異常レコードの場合

      p_ng_count := p_ng_count + 1;

    END IF;

  <<lb_upd_c220d>>
    NULL;

    -- [振替依頼情報IF]を更新（伝票番号、入出庫履歴No., 処理結果コード、プロセスID
    -- ＝処理日時、振替連携日時以外）
    UPDATE c_c220d c
       SET peve_order_num = v_peve_order_num,
           rec_iss_no     = v_rec_iss_no,
           res_code       = v_res_code,
           proc_id        = p_process_id,
           lock_date      = TRUNC(SYSDATE),
           lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
           update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
           update_program = p_program_id,
           update_id      = p_user_id
     WHERE c.ccn          = p_ccn
       AND c.transfer_id  = rec.transfer_id
       AND c.transfer_seq = rec.transfer_seq;

    -- 2015-11-25 FW)Shige ADD-START Peve-037
    END IF;
    -- 2015-11-25 FW)Shige ADD-ENDT

  END LOOP;

  -- 正常終了エントリの[振替依頼情報IF]を更新（処理日時、振替連携日時）
  UPDATE c_c220d c
     SET proc_date          = SYSDATE,
         transfer_link_date = SYSDATE,
         lock_date          = TRUNC(SYSDATE),
         lock_time          = TO_CHAR(SYSDATE, 'HH24MISS'),
         update_dtm         = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program     = p_program_id,
         update_id          = p_user_id
   WHERE c.proc_id  = p_process_id
     AND c.res_code = c_msg_cd_normal_end;

  COMMIT;

  IF p_ok_count >= 1 THEN
    -- 正常件数が１件以上の場合

    -- 正常終了を設定
    p_res_code := c_res_code_ok;

  END IF;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;

    -- ★デバグ用
--  C_DBGMSG(c_program_name || '.' || g_active_proc, SQLERRM);

    -- 振替依頼データ仕掛品エラー設定
    p_ok_count := 0;
    pr_set_c220d_error(p_process_id, p_user_id, p_program_id, c_reason_code_wip, p_ng_count);

    -- 異常終了を設定
    p_res_code := c_res_code_error;

    RETURN;

END pr_update_e215d_for_wip;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [理論在庫]更新
  概要   : [論理在庫]を更新する。更新対象が存在しなかった場合には、追加する。
  名前   : pr_update_e215d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_e215d : IN  [振替依頼情報IF]抽出データ
*******************************************************************************/
PROCEDURE pr_update_e215d(p_e215d IN c_e215d%ROWTYPE) IS

  v_save_active_proc  CHAR(30);                   -- 実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_update_e215d';

  -- [理論在庫]を更新
  UPDATE c_e215d e
     SET qty            = e.qty + p_e215d.qty,
         lock_date      = TRUNC(SYSDATE),
         lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program = p_e215d.update_program,
         update_id      = p_e215d.update_id
   WHERE e.ccn          = p_e215d.ccn
     AND e.budget_group = p_e215d.budget_group
     AND e.stock_ym     = p_e215d.stock_ym
     AND e.item         = p_e215d.item
     AND e.revision     = p_e215d.revision;

  IF SQL%ROWCOUNT = 0 THEN

    -- [理論在庫]を出庫系追加
    INSERT
      INTO c_e215d (
           ccn,                 -- 会社コード
           budget_group,        -- 予算単位コード
           stock_ym,            -- 在庫年月
           item,                -- 品目
           revision,            -- 版数
           qty,                 -- 在庫数
           lock_date,           -- タイムスタンプ日付
           lock_time,           -- タイムスタンプ時刻
           insert_dtm,          -- データ登録日時
           insert_program,      -- データ登録元プログラム
           insert_id,           -- データ登録元リソース
           update_dtm,          -- データ更新日時
           update_program,      -- データ更新元プログラム
           update_id)           -- データ更新元リソース
    VALUES (
           p_e215d.ccn,
           p_e215d.budget_group,
           p_e215d.stock_ym,
           p_e215d.item,
           p_e215d.revision,
           p_e215d.qty,
           TRUNC(SYSDATE),                              -- タイムスタンプ日付
           TO_CHAR(SYSDATE, 'HH24MISS'),                -- タイムスタンプ時刻
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),   -- データ登録日時
           p_e215d.update_program,
           p_e215d.update_id,
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),   -- データ更新日時
           p_e215d.update_program,
           p_e215d.update_id);

  END IF;

  g_active_proc := v_save_active_proc;
  RETURN;

END pr_update_e215d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 材料振替依頼データ変換
  概要   : ワークフローが用意した[振替依頼情報IF]から材料のデータを取得し、
           [材料受入・出庫・移動TKIF]を生成する。
  名前   : pr_make_v604d_for_mat
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id : IN  プロセスID
    p_user_id    : IN  ユーザID
    p_program_id : IN  プログラムID
    p_ccn        : IN  会社コード
    p_res_code   : OUT 処理結果コード（0: 正常終了、1: データなし、2: 異常終了）
    p_ok_count   : OUT 正常件数
    p_ng_count   : OUT 異常件数
*******************************************************************************/
PROCEDURE pr_make_v604d_for_mat(
  p_process_id  IN  c_v604d.process_id%TYPE,
  p_user_id     IN  c_v604d.update_id%TYPE,
  p_program_id  IN  c_v604d.update_program%TYPE,
  p_ccn         IN  c_v604d.ccn%TYPE,
  p_res_code    OUT NUMBER,
  p_ok_count    OUT NUMBER,
  p_ng_count    OUT NUMBER)
IS

  -- 自律型トランザクションを定義
  PRAGMA AUTONOMOUS_TRANSACTION;

  -- [振替依頼情報IF]から仕掛品データを抽出するカーソル
  CURSOR cu_c220d IS
    SELECT c.transfer_id,
           c.transfer_seq,
           c.proc_type AS num_type,
           c.mas_loc,
           CASE
             WHEN c.reason LIKE 'B4%' THEN
               c_proc_type_transfer
             WHEN c.reason LIKE 'B2%' AND c.buy_qty > 0 THEN
               c_proc_type_issue
             WHEN c.reason LIKE 'B2%' AND c.buy_qty < 0 THEN
               c_proc_type_receipt
             ELSE
               c_glovia_null_string
           END AS proc_type,
           c.item,
           c.revision,
           c.location,
           c.bin,
           c.budget_group,
           c.posting_date,
           CASE
             WHEN c.reason LIKE 'B4%' THEN
               c.reason
             WHEN c.reason LIKE 'B2%' AND c.buy_qty > 0 THEN
               c.reason
             WHEN c.reason LIKE 'B2%' AND c.buy_qty < 0 THEN
               SUBSTR(c.reason, 1, 1) || '1' || SUBSTR(c.reason, 3)
             ELSE
               c_glovia_null_string
           END AS reason,
           CASE
             WHEN c.reason LIKE 'B4%' THEN
               c_in_out_code_transfer
             WHEN c.reason LIKE 'B2%' AND c.buy_qty > 0 THEN
               c_in_out_code_issue
             WHEN c.reason LIKE 'B2%' AND c.buy_qty < 0 THEN
               c_in_out_code_receipt
             ELSE
               0
           END AS in_out_code,
           i.stock_um,
           ABS(c.buy_qty) * C_X9110Q.fn_get_um_scalar(i.buy_um, i.stock_um, -1) AS stock_qty,
           c.operator,
           c.peve_order_num,
           c.note,
           c.xfer_ccn,
           c.xfer_mas_loc,
           c.xfer_budget_group,
           c.xfer_location,
           c.xfer_bin,
           c_glovia_null_string AS vendor,
           c_glovia_null_string AS pur_loc,
           i.buy_um,
           ABS(c.buy_qty) AS buy_qty,
           c.buy_qty AS raw_buy_qty,
           c.rec_iss_no,
           CASE
             WHEN NOT REGEXP_LIKE (c.reason, '^B[24]') THEN
               -- 理由コードエラーの場合
               c_msg_cd_reason_code_error
             WHEN  NOT EXISTS (
                     SELECT *
                       FROM c_x113d x
                      WHERE x.ccn          = p_ccn
                        AND x.budget_group = c.budget_group )
               OR  ( NVL(c.xfer_budget_group, c_glovia_null_string) != c_glovia_null_string
                 AND NOT EXISTS (
                       SELECT *
                         FROM c_x113d x2
                        WHERE x2.ccn          = p_ccn
                          AND x2.budget_group = c.xfer_budget_group ) )
             THEN
               -- 予算単位エラーの場合
               c_msg_cd_budget_group_error
             WHEN C_X9110Q.fn_get_um_scalar(c.buy_um, i.stock_um, -1) = -1 THEN
               -- 単位換算エラーの場合
               c_msg_cd_unit_conv_error
             ELSE
               -- 正常の場合（■ここは仕掛品と異なる）
               c_glovia_null_string
           END AS res_code,
           NVL((
             SELECT SUBSTR(x3.code_key2, 1, 5)
               FROM c_x107d x3
              WHERE x3.ccn       = p_ccn
                AND x3.mas_loc   = c_mas_loc_all
                AND x3.code_key1 = c_code_key1_peve_project
                AND x3.characters_short1 = c.project_cd
                AND ROWNUM = 1),
             c.project_cd) AS project_cd,
           NVL((
             SELECT SUBSTR(x4.code_key2, 1, 5)
               FROM c_x107d x4
              WHERE x4.ccn       = p_ccn
                AND x4.mas_loc   = c_mas_loc_all
                AND x4.code_key1 = c_code_key1_peve_project
                AND x4.characters_short1 = c.xfer_project_cd
                AND ROWNUM = 1),
             c.xfer_project_cd) AS xfer_project_cd,
           c.xfer_approval_no
      FROM c_c220d c
     INNER JOIN item_ccn i
        ON i.ccn      = c.ccn
       AND i.item     = c.item
       AND i.revision = c.revision
     WHERE c.proc_date IS NULL  -- 処理日時が空のエントリが対象
       AND c.reason LIKE c_reason_code_mat
       -- 2015-10-09 cr) iwase MOD-START
       -- 2015-11-25 FW)Shige DEL-START Peve-037
       --AND c.buy_qty <> 0
       -- 2015-11-25 FW)Shige DEL-ENDT
       -- 2015-10-09 cr) iwase MOD-END
       AND ROWNUM <= c_v604d_seq_max
     ORDER BY c.transfer_id ASC,
              TO_NUMBER(c.transfer_seq) ASC;

  v_res_code        c_c220d.res_code%TYPE;
  v_seq             NUMBER(3);
  v_ret_code        NUMBER;
  v_peve_order_num  c_c206d.peve_order_num%TYPE;
  v_rec_iss_no      c_c206d.rec_iss_no%TYPE;
  v_c220d_rvsxfer   cu_c220d%ROWTYPE;             -- 逆方向移動用

  -- 内部プロシジャ： [材料受入・出庫・移動TKIF]追加
  PROCEDURE ipr_add_v604d(
    q_c220d           IN     cu_c220d%ROWTYPE,
    q_peve_order_num  IN     c_v604d.peve_order_num%TYPE,
    q_rec_iss_no      IN     c_v604d.rec_iss_no%TYPE,
    q_res_code        IN     c_v604d.res_code%TYPE,
    q_seq             IN OUT NUMBER)
  IS

    x_save_active_proc  CHAR(30);                   -- 実行中プロシジャ名

  BEGIN

    -- 実行中プロシジャ名を退避、設定
    x_save_active_proc := g_active_proc;
    g_active_proc := 'ipr_add_v604d';

    q_seq := q_seq + 1;

    -- [振替依頼情報IF]から[材料受入・出庫・移動TKIF]を生成
    INSERT
      INTO c_v604d(
           process_id,             -- プロセスID
           ccn,                    -- 会社コード
           mas_loc,                -- マスタLOC
           seq,                    -- 順序番号
           proc_type,              -- 処理種別
           item,                   -- 品目
           revision,               -- 版数
           location,               -- ロケーション
           bin,                    -- 棚
           budget_group,           -- 予算単位
           posting_date,           -- 処理日
           reason,                 -- 理由
           in_out_code,            -- 入出庫コード
           stock_um,               -- 在庫単位
           stock_qty,              -- 入出庫数
           operator,               -- 処理担当
           peve_order_num,         -- 伝票番号
           note,                   -- 備考
           xfer_ccn,               -- 移動先会社コード
           xfer_mas_loc,           -- 移動先マスタLOC
           xfer_budget_group,      -- 移動先予算単位
           xfer_location,          -- 移動先ロケーション
           xfer_bin,               -- 移動先棚
           vendor,                 -- 仕入先
           pur_loc,                -- 購買LOC
           buy_um,                 -- 購買単位
           buy_qty,                -- 購買数
           buy_unit_price,         -- 購買単価
           buy_amt,                -- 購買金額
           rec_iss_no,             -- 入出庫No
           recv_no,                -- 受入No
           issue_report_flg,       -- 出庫明細書対象フラグ
           lot_no,                 -- ロットNo
           res_code,               -- 処理結果コード
           project_cd,             -- プロジェクトコード
           xfer_project_cd,        -- 相手先プロジェクトコード
           user_alpha1,            -- ユーザ英字１
           user_alpha2,            -- ユーザ英字２
           lock_date,              -- タイムスタンプ日付
           lock_time,              -- タイムスタンプ時刻
           insert_dtm,             -- データ登録日時
           insert_program,         -- データ登録元プログラム
           insert_id,              -- データ登録元リソース
           update_dtm,             -- データ更新日時
           update_program,         -- データ更新元プログラム
           update_id)              -- データ更新元リソース
    VALUES (
           p_process_id,
           p_ccn,
           q_c220d.mas_loc,
           TO_CHAR(q_seq, 'FM0000'),
           q_c220d.proc_type,
           q_c220d.item,
           q_c220d.revision,
           q_c220d.location,
           q_c220d.bin,
           q_c220d.budget_group,
           q_c220d.posting_date,
           q_c220d.reason,
           q_c220d.in_out_code,
           q_c220d.stock_um,
           q_c220d.stock_qty,
           q_c220d.operator,
           q_peve_order_num,
           q_c220d.note,
           q_c220d.xfer_ccn,
           q_c220d.xfer_mas_loc,
           q_c220d.xfer_budget_group,
           q_c220d.xfer_location,
           q_c220d.xfer_bin,
           c_glovia_null_string,                        -- 仕入先
           c_glovia_null_string,                        -- 購買LOC
           q_c220d.buy_um,
           q_c220d.buy_qty,
           c_glovia_null_number,                        -- 購買単価
           c_glovia_null_number,                        -- 購買金額
           q_rec_iss_no,
           c_glovia_null_string,                        -- 受入No
           c_glovia_null_string,                        -- 出庫明細書対象フラグ
           c_glovia_null_string,                        -- ロットNo
           q_res_code,
           q_c220d.project_cd,
           q_c220d.xfer_project_cd,
           LPAD(c_glovia_yes, 3, c_glovia_null_string), -- user_alpha1（振替WF連携フラグ='Y'）
           RPAD(q_c220d.transfer_seq, 10, c_glovia_null_string) || q_c220d.xfer_approval_no,
                                                        -- user_alpha2（振替連番＋相手先決裁番号）
           TRUNC(SYSDATE),                              -- タイムスタンプ日付
           TO_CHAR(SYSDATE, 'HH24MISS'),                -- タイムスタンプ時刻
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),   -- データ登録日時
           p_program_id,                                -- データ登録元プログラム
           q_c220d.transfer_id,                         -- データ登録元リソース
                                                        -- （★振替IDが20桁に拡張されたため）
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),   -- データ更新日時
           p_program_id,                                -- データ更新元プログラム
           p_user_id);                                  -- データ更新元リソース

    g_active_proc := x_save_active_proc;
    RETURN;

  END ipr_add_v604d;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  g_active_proc := 'pr_make_v604d_for_mat';

  -- 指定されたプロセスIDに一致する[材料受入・出庫・移動TKIF]を削除
  DELETE
    FROM c_v604d v
   WHERE v.process_id = p_process_id;

  -- デフォールトの処理結果コードとしてデータなしを設定
  p_res_code := c_res_code_no_data;
  p_ok_count := 0;
  p_ng_count := 0;

  -- [振替依頼情報IF]順序番号の初期値を設定
  v_seq := 0;

  -- [振替依頼情報IF]から材料データを抽出
  FOR rec IN cu_c220d LOOP

    -- 2015-11-25 FW)Shige ADD-START Peve-037
    -- 数量が0の場合、または、移動で移動元／先が同じ場合、読み飛ばし（処理対象外）する
    IF rec.raw_buy_qty = 0 OR
       ((rec.in_out_code = c_in_out_code_transfer) AND
        (p_ccn = rec.xfer_ccn AND rec.mas_loc = rec.xfer_mas_loc AND rec.location = rec.xfer_location AND rec.bin = rec.xfer_bin)) THEN

       -- 処理結果コード
       IF rec.buy_qty = 0 THEN
          v_res_code := c_msg_cd_buy_qty_warning;
       ELSE
          v_res_code := c_msg_cd_loc_bin_warning;
       END IF;

       -- [振替依頼情報IF]を更新（伝票番号、入出庫履歴No., 処理結果コード、プロセスID
       -- ※ 処理日時、振替連携日時以外）
       UPDATE c_c220d c
          SET res_code       = v_res_code,
              proc_id        = p_process_id,
              proc_date      = SYSDATE,
              lock_date      = TRUNC(SYSDATE),
              lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
              update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
              update_program = p_program_id,
              update_id      = p_user_id
        WHERE c.ccn          = p_ccn
          AND c.transfer_id  = rec.transfer_id
          AND c.transfer_seq = rec.transfer_seq;
    ELSE
    -- 2015-11-25 FW)Shige ADD-END

    -- 抽出時処理結果コードを設定
    v_res_code := rec.res_code;

    -- 伝票番号の初期値を設定
    IF RTRIM(rec.peve_order_num) IS NULL THEN
      -- 伝票番号未設定の場合

      v_peve_order_num := c_glovia_null_string;

    ELSE
    -- 伝票番号設定済の場合

      v_peve_order_num := rec.peve_order_num;

    END IF;

    -- 入出庫履歴No.の初期値を設定
    IF RTRIM(rec.rec_iss_no) IS NULL THEN
      -- 入出庫履歴No.未設定の場合

      v_rec_iss_no := c_glovia_null_string;

    ELSE
      -- 入出庫履歴No.設定済の場合

      v_rec_iss_no := rec.rec_iss_no;

    END IF;

    IF v_res_code = c_glovia_null_string THEN
      -- 正常レコードの場合

      IF RTRIM(rec.peve_order_num) IS NULL THEN
        -- 伝票番号未設定の場合

        -- 伝票番号を取得
        C_X9124Q.pr_get_peve_order_num(
          p_ccn            => p_ccn,
          p_mas_loc        => rec.mas_loc,
          p_num_type       => c_num_type_peve_order,
          p_ret_code       => v_ret_code,
          p_peve_order_num => v_peve_order_num,
          p_user_id        => p_user_id,
          p_program_id     => p_program_id);

        IF v_ret_code != C_X9124Q.c_ret_code_ok THEN
          -- 伝票番号取得失敗の場合

          p_ng_count := p_ng_count + 1;

          GOTO lb_update_c220d;

        END IF;

      END IF;

      IF RTRIM(rec.rec_iss_no) IS NULL THEN
        -- 入出庫履歴No.未設定の場合

        -- 入出庫履歴No.を取得
        C_X9123Q.pr_get_rec_iss_no(
          p_ccn             => p_ccn,
          p_mas_loc         => rec.mas_loc,
          p_num_type        => rec.num_type,
          p_peve_order_date => rec.posting_date,
          p_ret_code        => v_ret_code,
          p_rec_iss_no      => v_rec_iss_no,
          p_user_id         => p_user_id,
          p_program_id      => p_program_id);

        IF v_ret_code != C_X9123Q.c_ret_code_ok THEN
          -- 入出庫履歴No.取得失敗の場合

          p_ng_count := p_ng_count + 1;

          GOTO lb_update_c220d;

        END IF;

      END IF;

      IF rec.proc_type = c_proc_type_transfer AND rec.raw_buy_qty < 0 THEN
        -- 移動で数量が負値の場合

        -- 移動元・先を逆転して設定
        v_c220d_rvsxfer.mas_loc           := rec.xfer_mas_loc;
        v_c220d_rvsxfer.proc_type         := rec.proc_type;
        v_c220d_rvsxfer.item              := rec.item;
        v_c220d_rvsxfer.revision          := rec.revision;
        v_c220d_rvsxfer.location          := rec.xfer_location;
        v_c220d_rvsxfer.bin               := rec.xfer_bin;
        v_c220d_rvsxfer.budget_group      := rec.xfer_budget_group;
        v_c220d_rvsxfer.posting_date      := rec.posting_date;
        v_c220d_rvsxfer.reason            := rec.reason;
        v_c220d_rvsxfer.in_out_code       := rec.in_out_code;
        v_c220d_rvsxfer.stock_um          := rec.stock_um;
        v_c220d_rvsxfer.stock_qty         := rec.stock_qty;
        v_c220d_rvsxfer.operator          := rec.operator;
        v_c220d_rvsxfer.note              := rec.note;
        v_c220d_rvsxfer.xfer_ccn          := rec.xfer_ccn;
        v_c220d_rvsxfer.xfer_mas_loc      := rec.mas_loc;
        v_c220d_rvsxfer.xfer_budget_group := rec.budget_group;
        v_c220d_rvsxfer.xfer_location     := rec.location;
        v_c220d_rvsxfer.xfer_bin          := rec.bin;
        v_c220d_rvsxfer.buy_um            := rec.buy_um;
        v_c220d_rvsxfer.buy_qty           := rec.buy_qty;
        v_c220d_rvsxfer.project_cd        := rec.xfer_project_cd;
        v_c220d_rvsxfer.xfer_project_cd   := rec.project_cd;
        v_c220d_rvsxfer.transfer_seq      := rec.transfer_seq;
        v_c220d_rvsxfer.xfer_approval_no  := rec.xfer_approval_no;
        v_c220d_rvsxfer.transfer_id       := rec.transfer_id;

      END IF;

      -- [振替依頼情報IF]を追加
      IF rec.proc_type = c_proc_type_transfer AND rec.raw_buy_qty < 0 AND
          v_res_code = c_glovia_null_string
      THEN
        -- 移動で数量が負値で、かつ、正常の場合

        ipr_add_v604d(v_c220d_rvsxfer, v_peve_order_num, v_rec_iss_no, v_res_code, v_seq);

      ELSE
        -- それ以外の場合

        ipr_add_v604d(rec, v_peve_order_num, v_rec_iss_no, v_res_code, v_seq);

      END IF;

      p_ok_count := p_ok_count + 1;

    ELSE
      -- 異常レコードの場合

      p_ng_count := p_ng_count + 1;

    END IF;

  <<lb_update_c220d>>
    NULL;

    -- [振替依頼情報IF]を更新（伝票番号、入出庫履歴No., 処理結果コード、プロセスID）
    UPDATE c_c220d c
       SET peve_order_num = v_peve_order_num,
           rec_iss_no     = v_rec_iss_no,
           res_code       = v_res_code,
           proc_id        = p_process_id,
           lock_date      = TRUNC(SYSDATE),
           lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
           update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
           update_program = p_program_id,
           update_id      = p_user_id
     WHERE c.ccn          = p_ccn
       AND c.transfer_id  = rec.transfer_id
       AND c.transfer_seq = rec.transfer_seq;

    -- 2015-11-25 FW)Shige ADD-START Peve-037
    END IF;
    -- 2015-11-25 FW)Shige ADD-ENDT

  END LOOP;

  COMMIT;

  IF p_ok_count >= 1 THEN
    -- 正常件数が１件以上の場合

    -- 正常終了を設定
    p_res_code := c_res_code_ok;

  END IF;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;

    -- ★デバグ用
--  C_DBGMSG(c_program_name || '.' || g_active_proc, SQLERRM);

    -- 振替依頼データ全材料エラー設定
    pr_set_c220d_error(p_process_id, p_user_id, p_program_id, c_reason_code_mat, p_ng_count);

    -- 異常終了を設定
    p_res_code  := c_res_code_error;

    RETURN;

END pr_make_v604d_for_mat;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 振替依頼データエラー設定
  概要   : ワークフローが用意した全[振替依頼情報IF]に処理結果コード「E0267」を
           設定する。（処理日付が空のエントリが対象）
  名前   : pr_set_c220d_error
--------------------------------------------------------------------------------
  パラメタ一覧
    p_proc_id     : IN  処理ID
    p_user_id     : IN  ユーザID
    p_program_id  : IN  プログラムID
    p_reason_code : IN  理由コード
    p_ng_count    : OUT 異常件数
*******************************************************************************/
PROCEDURE pr_set_c220d_error(
  p_proc_id       IN  c_c220d.proc_id%TYPE,
  p_user_id       IN  c_c220d.update_id%TYPE,
  p_program_id    IN  c_c220d.update_program%TYPE,
  p_reason_code   IN  c_c220d.reason%TYPE,
  p_ng_count      OUT NUMBER)
IS

  v_save_active_proc  CHAR(30);                   -- 実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_set_c220d_error';

  p_ng_count := 0;

  -- [振替依頼情報IF]にエラーメッセージコード「E0267」を設定
  UPDATE c_c220d c
     SET res_code       = c_msg_cd_conv_error,
         proc_id        = p_proc_id,
         lock_date      = TRUNC(SYSDATE),
         lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program = p_program_id,
         update_id      = p_user_id
   WHERE c.proc_date IS NULL  -- 処理日時が空のエントリが対象
     AND c.reason LIKE p_reason_code
     AND ROWNUM <= c_v604d_seq_max;

  p_ng_count := SQL%ROWCOUNT;

  COMMIT;

  g_active_proc := v_save_active_proc;
  RETURN;

END pr_set_c220d_error;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 材料振替依頼情報IF処理結果コード設定
  概要   : W/Fが用意した[振替依頼情報IF]に処理結果コードを設定する。
           入庫・出庫・移動/失敗件数を取得し、[材料受入・出庫・移動TKIF]を削除する。
  名前   : pr_set_res_code
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id : IN  プロセスID
    p_user_id    : IN  ユーザID
    p_program_id : IN  プログラムID
    p_ok_count   : OUT 入庫・出庫・移動件数（正常件数）
    p_ng_count   : OUT 入庫・出庫・移動失敗件数（異常件数）
*******************************************************************************/
PROCEDURE pr_set_res_code(
  p_process_id  IN  c_v604d.process_id%TYPE,
  p_user_id     IN  c_c220d.update_id%TYPE,
  p_program_id  IN  c_c220d.update_program%TYPE,
  p_ok_count    OUT NUMBER,
  p_ng_count    OUT NUMBER)
IS

  -- 自律型トランザクションを定義
  PRAGMA AUTONOMOUS_TRANSACTION;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  g_active_proc := 'pr_set_res_code';

  p_ok_count := 0;
  p_ng_count := 0;

  -- [振替依頼情報IF]に処理結果コードを設定
  MERGE
   INTO c_c220d c
  USING (
          SELECT v.ccn,
                 v.insert_id AS transfer_id,      -- ★振替IDが20桁に拡張されたため
                 RTRIM(SUBSTR(v.user_alpha2, 1, 4)) AS transfer_seq,
                 v.res_code,
                 CASE v.res_code
                   WHEN c_msg_cd_normal_end THEN
                     SYSDATE
                   ELSE
                     NULL
                 END AS proc_date
            FROM c_v604d v
           WHERE v.process_id = p_process_id
           ORDER BY v.seq ASC
        ) w
     ON (
              c.ccn          = w.ccn
          AND c.transfer_id  = w.transfer_id
          AND c.transfer_seq = w.transfer_seq
        )
   WHEN MATCHED THEN
          UPDATE
             SET res_code           = w.res_code,
                 proc_date          = w.proc_date,
                 transfer_link_date = w.proc_date,
                 lock_date          = TRUNC(SYSDATE),
                 lock_time          = TO_CHAR(SYSDATE, 'HH24MISS'),
                 update_dtm         = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
                 update_program     = p_program_id,
                 update_id          = p_user_id;

  -- 入庫・出庫・移動/失敗件数を取得
  SELECT SUM(CASE v.res_code WHEN c_msg_cd_normal_end THEN 1 ELSE 0 END) AS ok_count,
         SUM(CASE v.res_code WHEN c_msg_cd_normal_end THEN 0 ELSE 1 END) AS ng_count
    INTO p_ok_count,
         p_ng_count
    FROM c_v604d v
   WHERE v.process_id = p_process_id;

  -- [材料受入・出庫・移動TKIF]を削除
  DELETE
    FROM c_v604d v
   WHERE v.process_id = p_process_id;

  COMMIT;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;

    -- ★デバグ用
--  C_DBGMSG(c_program_name || '.' || g_active_proc, SQLERRM);

    RETURN;

END pr_set_res_code;

END C_C3403Q;
/
