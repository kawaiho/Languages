CREATE OR REPLACE PACKAGE GLOVIA.C_L0802Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 検収依頼データ変換
  概要   : 検収実績IFに登録された未処理データの購買オーダー受入を行う。
  名前   : C_L0802Q
  履歴   :
*******************************************************************************/

  -- 外部呼出し口
  PROCEDURE pr_make_v605d(
    p_process_id      IN  c_v605d.process_id%TYPE,
    p_user_id         IN  c_v605d.insert_id%TYPE,
    p_program_id      IN  c_v605d.insert_program%TYPE,
    p_ccn             IN  c_v605d.pur_ccn%TYPE,
    p_proc_date       IN  c_v605d.rec_date%TYPE,
    p_res_code        OUT VARCHAR2);

  PROCEDURE pr_set_result(
    p_ccn             IN  c_c208d.ccn%TYPE,
    p_proc_id         IN  c_l208d.proc_id%TYPE,
    p_user_id         IN  c_l208d.update_id%TYPE,
    p_program_id      IN  c_l208d.update_program%TYPE,
    p_proc_date       IN  c_l208d.proc_date%TYPE,
    p_out_res_code    OUT VARCHAR2);

END C_L0802Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_L0802Q AS

  -- グローバル定数
  c_program_name              CONSTANT VARCHAR2(8) := 'C_L0802Q'; -- プログラムID
  c_res_code_ok               CONSTANT VARCHAR2(5) := 'I0002';    -- 処理結果：正常終了
  c_res_code_no_data          CONSTANT VARCHAR2(5) := 'W0003';    -- 処理結果：処理対象データなし
  c_res_code_error            CONSTANT VARCHAR2(5) := 'E0001';    -- 処理結果：異常終了
  c_glovia_null_string        CONSTANT VARCHAR2(1) := ' ';        -- 空値（Glovia.com仕様）
  c_glovia_null_number        CONSTANT NUMBER := 0.0;             -- 空値（Glovia.com仕様）
  c_glovia_yes                CONSTANT VARCHAR2(1) := 'Y';        -- YES（Glovia.com仕様）
  c_dep_receipt               CONSTANT VARCHAR2(1) := 'Y';        -- 検収基準(部門検収)
  c_checked_comp              CONSTANT VARCHAR2(1) := '1';        -- 検収状態(完納)
  c_um_shiki                  CONSTANT VARCHAR2(2) := '式';       -- 単位が「式」
  c_num_type_peve_order       CONSTANT VARCHAR2(30) := 'PEVE_ORDER_NUM';
                                                                  -- 番号種別：伝票番号
  c_num_type_receipt_po       CONSTANT VARCHAR2(30) := 'RECEIPT_PO';
                                                                  -- 番号種別：peve受入No
  c_reason_receipt_po         CONSTANT VARCHAR2(4) := 'C101';     -- 理由：PO受入
  c_in_out_code_inout         CONSTANT NUMBER(2,0) := 9;          -- 入出庫コード：入庫即出庫
  c_msg_cd_normal_end         CONSTANT VARCHAR2(5) := 'I0002';    -- メッセージCD：正常終了
  c_msg_cd_abnormal_end       CONSTANT VARCHAR2(5) := 'E0001';    -- メッセージCD：異常終了
  c_v605d_seq_max             CONSTANT NUMBER := 9999;            -- [C_V605D]SEQ最大値

  -- グローバル変数定義
  g_active_proc     CHAR(30);                     -- 実行中プロシジャ名
  g_error_message   VARCHAR2(2048);
  g_error_code      NUMBER(5);
  g_buffer          VARCHAR2(1024);               -- 作業領域
  g_log_file_name   VARCHAR2(256);                -- ログファイル名

  -- 検収実績IF全エラー設定
  PROCEDURE pr_set_l208d_error_all(
    p_proc_id     IN  c_l208d.proc_id%TYPE,
    p_user_id     IN  c_l208d.insert_id%TYPE,
    p_program_id  IN  c_l208d.insert_program%TYPE,
    p_proc_date   IN  c_l208d.proc_date%TYPE);

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 検収依頼データ変換
  概要   : ワークフローが用意した[検収実績IF]から[購買オーダ受入TKIF]を生成する。
  名前   : pr_make_v605d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id  : IN  プロセスID
    p_user_id     : IN  ユーザID
    p_program_id  : IN  プログラムID
    p_ccn         : IN  会社コード
    p_proc_date   : IN  実行日
    p_res_code    : OUT 処理結果コード（I0002: 正常終了、W0003: データなし、E0001: 異常終了）
*******************************************************************************/
PROCEDURE pr_make_v605d(
  p_process_id    IN  c_v605d.process_id%TYPE,
  p_user_id       IN  c_v605d.insert_id%TYPE,
  p_program_id    IN  c_v605d.insert_program%TYPE,
  p_ccn           IN  c_v605d.pur_ccn%TYPE,
  p_proc_date     IN  c_v605d.rec_date%TYPE,
  p_res_code      OUT VARCHAR2)
IS

  -- 自律型トランザクションを定義
  PRAGMA AUTONOMOUS_TRANSACTION;

  -- [検収実績IF]から検収対象データを抽出するカーソル
  CURSOR cu_l208d IS
    SELECT l208.ccn             AS ccn,
           l208.checked_num     AS checked_num,
           l208.checked_line    AS checked_line,
           c221.order_no        AS po_num,
           c203.po_line         AS po_line,
           c203.po_del_num      AS po_del_num,
           c203.delv_num        AS delv_num,
           c221.mas_loc         AS mas_loc,
           c221.item            AS item,
           c221.item_revision   AS revision,
           c202.delv_loc        AS location,
           c202.delv_bin        AS bin,
           c221.vendor          AS vendor,
           itc.location         AS pur_loc,
           itc.buy_um           AS buy_um,
           c221.unit_price      AS buy_unit_price,
           l208.checked_qty     AS buy_qty,
           l208.checked_amt     AS buy_amt,
           itc.stock_um         AS stock_um,
           l208.checked_qty     AS stock_qty,
           po.user_alpha1       AS budget_group,
           c203.delv_issue_no   AS delv_issue_no,
           ROW_NUMBER() OVER (
             PARTITION BY
               delv_issue_no
             ORDER BY
               po_num,
               po_line,
               po_del_num,
               delv_num
           )                    AS delv_issue_det_no,
           po.reqd_date         AS reqd_date,
           c221.qty_ord         AS ord_qty,
           c221.qty_ord         AS box_qty,
           c221.qty_ord         AS delv_qty,
           c221.ord_amt         AS delv_amt,
           c221.remarks         AS note,
           -- 決裁番号
           c221.approval_no     AS approval_no,
           -- 稟議枝番
           c221.approval_bno    AS approval_bno,
           -- １式かどうか
           CASE WHEN (c221.qty_ord = 1) AND (c221.um = c_um_shiki) THEN 1 ELSE 0 END AS is_isshiki
      FROM c_l208d l208
     INNER JOIN c_c221d c221
        ON l208.order_rqt_id    = c221.order_rqt_id
       AND l208.branch_no       = c221.branch_no
     INNER JOIN po
        ON c221.ccn             = po.pur_ccn
       AND c221.order_no        = po.po_num
     INNER JOIN item_ccn itc
        ON po.pur_ccn           = itc.ccn
       AND po.item              = itc.item
       AND po.revision          = itc.revision
     INNER JOIN c_c202d c202
        ON po.pur_ccn           = c202.pur_ccn
       AND po.po_num            = c202.po_num
     INNER JOIN c_c203d c203
        ON po.pur_ccn           = c203.pur_ccn
       AND po.po_num            = c203.po_num
     WHERE l208.proc_date       IS NULL
       AND c221.vch_basis_flag  = c_dep_receipt
       AND c221.checked_flag    = c_checked_comp
       AND ROWNUM               <= c_v605d_seq_max
     ORDER BY
           l208.checked_num ASC,
           l208.checked_line ASC;

  v_ret_code        NUMBER;
  v_peve_order_num  c_v605d.peve_order_num%TYPE;
  v_recv_no         c_v605d.recv_no%TYPE;
  v_seq             c_v605d.seq%TYPE;
  v_seq_num         NUMBER;
  v_rec_v605d       c_v605d%ROWTYPE;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  g_active_proc := 'pr_make_v605d';

  -- デフォールトの処理結果コードとしてデータなしを設定
  p_res_code := c_res_code_no_data;

  -- 指定されたプロセスIDに一致する[購買オーダ受入TKIF]を削除
  DELETE
    FROM c_v605d v
   WHERE v.process_id = p_process_id;

  -- 順序番号を初期化
  v_seq_num := 0;

  -- [検収実績IF]から検収対象データを取得
  FOR rec IN cu_l208d LOOP

    BEGIN
      SELECT *
        INTO v_rec_v605d
        FROM c_v605d v
       WHERE v.pur_ccn = p_ccn
         AND v.po_num  = rec.po_num
         AND v.po_line = rec.po_line;

      -- 同一注文Noに対して受入対象レコードをマージする。
      UPDATE c_v605d v
--         SET buy_box_qty = v_rec_v605d.buy_box_qty + rec.buy_qty,             -- 受入箱数
--             buy_qty     = v_rec_v605d.buy_qty + rec.buy_qty,                 -- 受入数
--             buy_amt     = v_rec_v605d.buy_amt + rec.buy_amt,                 -- 受入金額
--             stock_qty   = v_rec_v605d.stock_qty + rec.stock_qty              -- 入出庫数
         SET buy_box_qty = (
                            CASE WHEN rec.is_isshiki = 1
                            THEN rec.buy_qty
                            ELSE v_rec_v605d.buy_box_qty + rec.buy_qty
                            END
                           ),                                            -- 受入箱数
                 buy_qty = (
                            CASE WHEN rec.is_isshiki = 1
                            THEN rec.buy_qty
                            ELSE v_rec_v605d.buy_qty + rec.buy_qty
                            END
                           ),                                            -- 受入数
               stock_qty = (
                            CASE WHEN rec.is_isshiki = 1
                            THEN rec.stock_qty
                            ELSE v_rec_v605d.stock_qty + rec.stock_qty
                            END
                           ),                                            -- 入出庫数
             buy_amt     = v_rec_v605d.buy_amt + rec.buy_amt             -- 受入金額
       WHERE v.process_id = v_rec_v605d.process_id
         AND v.pur_ccn    = v_rec_v605d.pur_ccn
         AND v.po_num     = v_rec_v605d.po_num
         AND v.po_line    = v_rec_v605d.po_line
         AND v.po_del_num = v_rec_v605d.po_del_num
         AND v.delv_num   = v_rec_v605d.delv_num
         AND v.seq        = v_rec_v605d.seq;

    EXCEPTION
      WHEN NO_DATA_FOUND THEN

    -- 伝票番号を採番
    C_X9124Q.pr_get_peve_order_num(
      p_ccn             => p_ccn,
      p_mas_loc         => rec.mas_loc,
      p_num_type        => c_num_type_peve_order,
      p_ret_code        => v_ret_code,
      p_peve_order_num  => v_peve_order_num,
      p_user_id         => p_user_id,
      p_program_id      => p_program_id);

    IF v_ret_code != C_X9124Q.c_ret_code_ok THEN
      GOTO abend_proc;
    END IF;

    -- 受入Noを採番
    C_X9122Q.pr_get_recv_no(
      p_ccn             => p_ccn,
      p_mas_loc         => rec.mas_loc,
      p_num_type        => c_num_type_receipt_po,
      p_peve_order_date => p_proc_date,
      p_ret_code        => v_ret_code,
      p_recv_no         => v_recv_no,
      p_user_id         => p_user_id,
      p_program_id      => p_program_id);

    IF v_ret_code != C_X9122Q.c_ret_code_ok THEN
      GOTO abend_proc;
    END IF;

    -- 順序番号を加算
    v_seq_num := v_seq_num + 1;
    v_seq := LPAD(TO_CHAR(v_seq_num), 4, ' ');
    -- [検収実績IF]から[購買オーダ受入TKIF]を生成
    INSERT
      INTO c_v605d(
           process_id,              -- プロセスID
           pur_ccn,                 -- 会社コード
           po_num,                  -- 購買オーダー番号
           po_line,                 -- 購買オーダー明細番号
           po_del_num,              -- 購買オーダー納入明細番号
           delv_num,                -- 購買オーダー納入便番号
           seq,                     -- 順序番号
           mas_loc,                 -- マスタロケーション
           item,                    -- 品目
           revision,                -- 版数
           location,                -- ロケーション
           bin,                     -- 棚
           rec_date,                -- 受入日
           reason,                  -- 理由
           in_out_code,             -- 入出庫コード
           vendor,                  -- 仕入先コード
           pur_loc,                 -- 購買ロケーション
           buy_um,                  -- 購買単位
           buy_unit_price,          -- 購買単価
           buy_box_qty,             -- 受入箱数
           buy_qty,                 -- 受入数
           buy_amt,                 -- 受入金額
           stock_um,                -- 在庫単位
           stock_qty,               -- 入出庫数
           operator,                -- 受入担当
           budget_group,            -- 予算単位
           delv_issue_no,           -- 納品書No
           delv_issue_det_no,       -- 納品書明細No
           reqd_date,               -- 納期
           ord_qty,                 -- 注文数
           box_qty,                 -- 箱数
           delv_qty,                -- 納入予定数
           delv_amt,                -- 納入予定金額
           peve_order_num,          -- 伝票番号
           note,                    -- 備考
           recv_no,                 -- 受入No
           user_alpha2,             -- ユーザ英字２（決裁番号＋稟議枝番）
           lock_date,               -- タイムスタンプ日付
           lock_time,               -- タイムスタンプ時刻
           insert_dtm,              -- データ登録日時
           insert_program,          -- データ登録プログラム
           insert_id,               -- データ登録ID
           update_dtm,              -- データ更新日時
           update_program,          -- データ更新プログラム
           update_id)               -- データ更新ID
    VALUES (
           p_process_id,
           p_ccn,
           rec.po_num,
           rec.po_line,
           rec.po_del_num,
           rec.delv_num,
           v_seq,
           rec.mas_loc,
           rec.item,
           rec.revision,
           rec.location,
           rec.bin,
           p_proc_date,
           c_reason_receipt_po,
           c_in_out_code_inout,
           rec.vendor,
           rec.pur_loc,
           rec.buy_um,
           rec.buy_unit_price,
           rec.buy_qty,
           rec.buy_qty,
           rec.buy_amt,
           rec.stock_um,
           rec.stock_qty,
           p_user_id,
           rec.budget_group,
           rec.delv_issue_no,
           rec.delv_issue_det_no,
           rec.reqd_date,
           rec.ord_qty,
           rec.box_qty,
           rec.delv_qty,
           rec.delv_amt,
           v_peve_order_num,
           rec.note,
           v_recv_no,
           rec.approval_no || rec.approval_bno,
           TRUNC(SYSDATE),
           TO_CHAR(SYSDATE, 'HH24MISS'),
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
           p_program_id,
           p_user_id,
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
           p_program_id,
           p_user_id);
    END;

    -- [検収実績IF]の処理ID更新
    UPDATE c_l208d c
       SET c.proc_id        = p_process_id,
           c.lock_date      = TRUNC(SYSDATE),
           c.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
           c.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
           c.update_program = p_program_id,
           c.update_id      = p_user_id
     WHERE c.ccn            = rec.ccn
       AND c.checked_num    = rec.checked_num
       AND c.checked_line   = rec.checked_line;

  END LOOP;

  COMMIT;

  IF v_seq_num > 0 THEN
    -- 正常終了を設定
    p_res_code := c_res_code_ok;
  END IF;

  RETURN;

<<abend_proc>>
  ROLLBACK;

  -- 検収実績IF全エラー設定
  pr_set_l208d_error_all(p_process_id, p_user_id, p_program_id, p_proc_date);

  -- 異常終了を設定
  p_res_code := c_res_code_error;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN
    g_error_message := SQLERRM;
    g_error_code := SQLCODE;
    ROLLBACK;

    -- 検収実績IF全エラー設定
    pr_set_l208d_error_all(p_process_id, p_user_id, p_program_id, p_proc_date);

    -- 異常終了を設定
    p_res_code := c_res_code_error;

    RETURN;

END pr_make_v605d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 検収実績IF全エラー設定
  概要   : ワークフローが用意した[検収実績IF]に処理結果コード
           「E0001」を設定する。（処理結果コードが空のエントリが対象）
  名前   : pr_set_l208d_error_all
--------------------------------------------------------------------------------
  パラメタ一覧
    p_proc_id    : IN  処理ID
    p_user_id    : IN  ユーザID
    p_program_id : IN  プログラムID
    p_proc_date  : IN  処理日時
*******************************************************************************/
PROCEDURE pr_set_l208d_error_all(
  p_proc_id     IN  c_l208d.proc_id%TYPE,
  p_user_id     IN  c_l208d.insert_id%TYPE,
  p_program_id  IN  c_l208d.insert_program%TYPE,
  p_proc_date   IN  c_l208d.proc_date%TYPE)
IS

BEGIN

  -- 実行中プロシジャ名を退避、設定
  g_active_proc := 'pr_set_l208d_error_all';

  -- [検収実績IF]にエラーメッセージコード「E0001」を設定
  UPDATE c_l208d c
     SET res_code       = c_msg_cd_abnormal_end,
         proc_id        = p_proc_id,
         proc_date      = p_proc_date,
         lock_date      = TRUNC(SYSDATE),
         lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program = p_program_id,
         update_id      = p_user_id
   WHERE c.proc_date IS NULL  -- 処理日付が空のエントリが対象
     AND ROWNUM <= c_v605d_seq_max;

  COMMIT;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;

    RETURN;

END pr_set_l208d_error_all;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 検収実績IFの更新、受入エラー履歴の作成
  概要   : 購買オーダ受入TKIFの処理結果コードを元に[検収実績IF]に処理結果コード、処理日時を設定する。
  　　　　 受入エラーありの場合、受入エラー履歴を作成する。
  名前   : pr_set_result
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn         : IN  会社コード
    p_proc_id     : IN  処理ID
    p_user_id     : IN  ユーザID
    p_program_id  : IN  プログラムID
    p_proc_date   : IN  処理日時
    p_out_res_code: OUT 処理結果コード(OUT)
*******************************************************************************/
PROCEDURE pr_set_result(
  p_ccn             IN  c_c208d.ccn%TYPE,
  p_proc_id         IN  c_l208d.proc_id%TYPE,
  p_user_id         IN  c_l208d.update_id%TYPE,
  p_program_id      IN  c_l208d.update_program%TYPE,
  p_proc_date       IN  c_l208d.proc_date%TYPE,
  p_out_res_code    OUT VARCHAR2)
IS

  -- [購買オーダ受入TKIF]から受入データを抽出するカーソル
  CURSOR cu_v605d IS
	SELECT
	    v605.pur_ccn           as pur_ccn            -- [購買オーダ受入TKIF]会社コード
	   ,v605.po_num            as po_num             -- [購買オーダ受入TKIF]購買オーダ番号
	   ,v605.po_line           as po_line            -- [購買オーダ受入TKIF]購買オーダ明細番号
	   ,v605.delv_num          as delv_num           -- [購買オーダ受入TKIF]棚
	   ,v605.mas_loc           as mas_loc            -- [購買オーダ受入TKIF]マスタLOC
	   ,v605.item              as item               -- [購買オーダ受入TKIF]品番
	   ,v605.revision          as revision           -- [購買オーダ受入TKIF]版数
	   ,v605.location          as location           -- [購買オーダ受入TKIF]ロケーション
	   ,v605.bin               as bin                -- [購買オーダ受入TKIF]棚
	   ,v605.rec_date          as rec_date           -- [購買オーダ受入TKIF]受入日
	   ,v605.vendor            as vendor             -- [購買オーダ受入TKIF]仕入先
	   ,v605.pur_loc           as pur_loc            -- [購買オーダ受入TKIF]購買ロケーション
	   ,v605.buy_um            as buy_um             -- [購買オーダ受入TKIF]購買単位
	   ,v605.buy_unit_price    as buy_unit_price     -- [購買オーダ受入TKIF]購買単価
	   ,v605.budget_group      as budget_group       -- [購買オーダ受入TKIF]予算単位
	   ,v605.delv_issue_no     as delv_issue_no      -- [購買オーダ受入TKIF]納品書No
	   ,v605.delv_issue_det_no as delv_issue_det_no  -- [購買オーダ受入TKIF]納品書明細No
	   ,v605.reqd_date         as reqd_date          -- [購買オーダ受入TKIF]納期
	   ,v605.box_qty           as box_qty            -- [購買オーダ受入TKIF]箱数
	   ,v605.delv_qty          as delv_qty           -- [購買オーダ受入TKIF]納入予定数
	   ,v605.res_code          as res_code           -- [購買オーダ受入TKIF]処理結果コード
	   ,c202.acm_qty           as acm_qty            -- [外付PO付加情報]収容数
	FROM
	    c_v605d v605
	    INNER JOIN
	    c_c202d c202 ON
	        c202.pur_ccn = v605.pur_ccn
	    AND c202.po_num  = v605.po_num
	    AND c202.po_line = v605.po_line
	WHERE
		v605.process_id = p_proc_id
	ORDER BY
	    v605.po_num
	   ,v605.po_line;

  v_err_date        c_c208d.err_date%TYPE;        -- エラー発生日付
  v_err_time        VARCHAR2(6);                  -- エラー発生時刻
  v_recv_process_no c_c208d.recv_process_no%TYPE; -- 処理連番

BEGIN

  -- 実行中プロシジャ名を退避、設定
  g_active_proc := 'pr_set_result';
  v_recv_process_no := 0;

	-- 業務日付を取得
	SELECT
	    TRUNC(SYSDATE)
	   ,TO_CHAR(SYSDATE ,'HH24MISS')
	INTO
	    v_err_date
	   ,v_err_time
	FROM
	    DUAL;

  FOR rec IN cu_v605d LOOP

    BEGIN
			v_recv_process_no := v_recv_process_no + 1;

			-- [検収実績IF]に処理結果コード、処理日時を設定
			UPDATE
			    c_l208d c
			SET
			    res_code       = rec.res_code
			   ,proc_date      = p_proc_date
			   ,lock_date      = TRUNC(SYSDATE)
			   ,lock_time      = TO_CHAR(SYSDATE,'HH24MISS')
			   ,update_dtm     = TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
			   ,update_program = p_program_id
			   ,update_id      = p_user_id
			WHERE
			    c.proc_id = p_proc_id
			AND ccn = rec.pur_ccn
			AND order_no = rec.po_num;

			IF SUBSTR(rec.res_code, 1, 1) = 'E' THEN

				-- [受入エラー履歴]を作成
				INSERT
				INTO
				    c_c208d
				(
				    ccn                -- 会社コード
				   ,mas_loc            -- マスタLOC
				   ,func_div           -- 機能種別
				   ,delv_issue_no      -- 納品書No
				   ,delv_issue_det_no  -- 納品書明細No
				   ,err_date           -- エラー発生日付
				   ,err_time           -- エラー発生時刻
				   ,process_id         -- プロセスID
				   ,recv_process_no    -- 処理連番
				   ,budget_group       -- 予算単位
				   ,recv_loc           -- 受入ロケーション
				   ,recv_bin           -- 受入棚
				   ,rec_date           -- 受入日
				   ,vendor             -- 仕入先
				   ,pur_loc            -- 購買ロケーション
				   ,operator           -- 受入担当
				   ,item               -- 品番
				   ,revision           -- 版数
				   ,order_num          -- 注文No
				   ,po_line            -- POライン
				   ,reqd_date          -- 納期
				   ,delv_num           -- 受入便番号
				   ,acm_qty            -- 収容数
				   ,box_qty            -- 箱数
				   ,delv_qty           -- 納入（予定）数
				   ,um                 -- 単位
				   ,unit_price         -- 単価
				   ,err_code           -- エラーコード
				   ,lock_date          --
				   ,lock_time          --
				   ,insert_dtm         --
				   ,insert_program     --
				   ,insert_id          --
				   ,update_dtm         --
				   ,update_program     --
				   ,update_id          --
	      )
				VALUES
				(
				    p_ccn
				   ,rec.mas_loc
				   ,'L08'
				   ,rec.delv_issue_no
				   ,rec.delv_issue_det_no
				   ,v_err_date
				   ,v_err_time
				   ,p_proc_id
				   ,v_recv_process_no
				   ,rec.budget_group
				   ,rec.location
				   ,rec.bin
				   ,rec.rec_date
				   ,rec.vendor
				   ,rec.pur_loc
				   ,p_user_id
				   ,rec.item
				   ,rec.revision
				   ,rec.po_num
				   ,rec.po_line
				   ,rec.reqd_date
				   ,rec.delv_num
				   ,rec.acm_qty
				   ,rec.box_qty
				   ,rec.delv_qty
				   ,rec.buy_um
				   ,rec.buy_unit_price
				   ,rec.res_code
				   ,TRUNC(SYSDATE)
				   ,TO_CHAR(SYSDATE,'HH24MISS')
				   ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
				   ,p_program_id
				   ,p_user_id
				   ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
				   ,p_program_id
				   ,p_user_id
				);

			END IF;

    END;

  END LOOP;

  -- 購買オーダ受入TKIFから処理対象レコードを削除
	DELETE
	FROM
	    c_v605d
	WHERE
	    process_id = p_proc_id;

  COMMIT;

  p_out_res_code := c_res_code_ok;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;

    p_out_res_code := c_res_code_error;

    RETURN;

END pr_set_result;

END C_L0802Q;
/
