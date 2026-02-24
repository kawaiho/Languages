CREATE OR REPLACE PACKAGE GLOVIA.C_C5602Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 発注依頼データ変換
  概要   : W/Fが用意した[発注依頼データ変換IF]から[購買オーダ登録、変更TKIF]を
           生成する。
           また、[発注依頼データ変換IF]に作成した購買オーダの番号を設定する。
           さらに、[発注依頼データ変換IF]に納入日を設定する。
  名前   : C_C5602Q
  履歴   :
    2014-02-13  FW)ISHIGURO  新規作成  V1.001
    2014-03-12  FW)ISHIGURO  修正      V1.002
     1) 処理件数（正常/異常）を返す。
     2) マスタLOCを[発注依頼データ変換IF]から取得する。
     3) 納入場所を[汎用マスタ]から取得する。
    2014-03-21  FW)ISHIGURO  修正      V1.003
     1) [発注依頼データ変換IF]処理結果コードの追加に対応する。
     2) [発注依頼データ変換IF]に保全品フラグを設定する。
    2014-03-28  FW)ISHIGURO  修正      V1.004
     1) 繰返品非在庫品をAGC2-6, AGC9に拡張する。
     2) [購買オーダ登録、変更TKIF]に繰返品非在庫品フラグを設定する。
    2014-04-04  FW)ISHIGURO  修正      V1.005
     1) [発注依頼データ変換IF]の変更に対応する。
        ① 主キーが発注依頼IDと枝番になった。（旧主キーは発注依頼IDのみ）
        ② 見積依頼Noの枝番が削除された。
        ③ [発注依頼データ変換IF]プロジェクトコードの仕様変更－6桁で渡された値を
           5桁に変換して設定する。
        ④ 保全品フラグがなくなった。代わりに、AGC5の場合、保全品の条件を調べ、
           その結果を保全品フラグに設定する。
        ⑤ [発注依頼データ変換IF]に経理承認日時以降、税区分までのカラムが追加
           された。
        ⑥ ユーザ英字1以降のpeve-MaCS標準カラムが追加された。
     2) 納期がpeve業務日付に対して過去だった場合、翌日に置き換える。
    2014-04-11  FW)ISHIGURO  修正      V1.006
     － 納入日設定プロシジャを追加する。
    2014-05-06  FW)ISHIGURO  修正      V1.007
     － [発注依頼データ変換IF]予算単位が[予算単位マスタ]に存在するかチェックする。
        存在しなかった場合には、その旨エラーメッセージコードを設定する。
    2014-05-19  FW)ISHIGURO  修正      V1.008
     1) 収容数を[外付品目マスタ]から取得するように修正する。
     2) 発注日にはNULLを設定する。また、[発注依頼データ変換IF]に処理結果と購買
        オーダ番号を設定するとき、[購買オーダヘッダ]発注日を設定する。(05/21)
     3) 単位を[品目マスタ]から取得するように修正する。(05/23)
    2014-12-02  FW)ISHIGURO  修正      V1.009
     1) [発注依頼データ変換IF]予算単位が[予算単位マスタ]に存在しなかった場合
        には、処理日付をNULLのままとする。
     2) [発注依頼データ変換IF]から処理対象を抽出するとき、処理結果コードではなく
        処理日付を見るように修正する。
    2015-02-13  FW)ISHIGURO  修正      V1.010
     1) 発注依頼データ注文No.設定で、処理結果コードが正常終了でなかった場合には、
        処理日時にNULLを設定する。
     2) 発注依頼データ全エラー設定の場合も、処理日時にNULLを設定する。
    2015-10-08  FW)SHIGEMATSU  修正
     － [発注依頼データ変換IF]オーダ数が正値であることを検索条件に追加する。
    2016-03-11  FW)SHIMIZU  修正       V2.001
     1) 発注依頼データ変換で、[発注依頼データ変換_投資予算IF]の
        変換処理を追加する。
     2) 発注依頼データI/F注文No.設定で、[発注依頼データ変換_投資予算IF]の
        注文No.設定処理を追加する。
     3) 発注振分情報追加を追加する。(G)
     4) 発注依頼データ変換_投資予算IF納入日設定、検収実績IF処理結果等設定を
        行う。(G)
     5) 指定されたオーダNo.に対する発注依頼データ変換_投資予算IFプロジェクト
        コードを返す。(G)
    2016-04-27  FW)ISHIGURO  修正      V2.002
     1) 発注依頼データ変換および発注依頼データI/F注文No.設定で、
        [発注依頼データ変換IF]を更新するとき、1レコード単位にCOMMITするように
        修正する。
     2) SQL例外が発生したときC_DBGLOGによりログ出力するように修正する。
    2016-10-20  FW)Shige  修正      V2.003
     1) [発注依頼データ変換IF]検収予定日を変更後検収予定日(USER_DATE)に設定する。
        過去納期が翌日日付に変換されている場合で、変換後納期＞検収予定日となる
        場合は変更後検収予定日(USER_DATE)に変換後納期を設定する。
    2017-09-11  CR)TATAMI  修正  V2.004
     1) 納入日に検収実績IFの部門確認日を設定するように変更しました。
*******************************************************************************/

  -- 発注依頼データ変換
  -- ■購買オーダ登録前に呼び出される。手書伝票、投資予算共用
  PROCEDURE pr_make_v603d(
    p_message_id    IN  c_v603d.message_id%TYPE,
    p_user_id       IN  c_v603d.insert_id%TYPE,
    p_program_id    IN  c_v603d.insert_program%TYPE,
    p_ccn           IN  c_v603d.pur_ccn%TYPE,
    p_commit_mode   IN  VARCHAR2,
    p_res_code      OUT VARCHAR2,
    p_ok_count      OUT NUMBER,
    p_ng_count      OUT NUMBER);

  -- 発注依頼データI/F注文No.設定
  -- ■購買オーダ登録後に、成功/失敗にかかわらず呼び出される。手書伝票、投資予算共用
  PROCEDURE pr_set_order_no(
    p_message_id  IN  c_v603d.message_id%TYPE,
    p_user_id     IN  c_c218d.insert_id%TYPE,
    p_program_id  IN  c_c218d.insert_program%TYPE,
    p_ok_count    OUT NUMBER,
    p_ng_count    OUT NUMBER);

  -- 発注振分情報追加
  -- ■購買オーダ登録成功時に呼び出される。投資予算の場合のみ
  PROCEDURE pr_add_l209d(
    p_message_id  IN  c_c221d.proc_id%TYPE,
    p_user_id     IN  c_l209d.insert_id%TYPE,
    p_program_id  IN  c_l209d.insert_program%TYPE,
    p_ccn         IN  c_l209d.ccn%TYPE,
    p_res_code    OUT VARCHAR2);

  -- 発注依頼データI/F納入日設定
  -- ■購買オーダ受入成功時に呼び出される。手書伝票の場合のみ
  PROCEDURE pr_set_delv_date(
    p_ccn         IN  c_c218d.ccn%TYPE,
    p_order_no    IN  c_c218d.order_no%TYPE,
    p_delv_date   IN  c_c218d.delv_date%TYPE,
    p_user_id     IN  c_c218d.update_id%TYPE,
    p_program_id  IN  c_c218d.update_program%TYPE,
    p_res_code    OUT VARCHAR2);

  -- 発注依頼データ変換_投資予算IF納入日設定
  -- ■購買オーダ受入成功時に呼び出される。投資予算の場合のみ
  PROCEDURE pr_set_delv_date_of_c221d(
    p_ccn         IN  c_c221d.ccn%TYPE,
    p_order_no    IN  c_c221d.order_no%TYPE,
    p_delv_date   IN  c_c221d.delv_date_cmp%TYPE,
    p_user_id     IN  c_c221d.update_id%TYPE,
    p_program_id  IN  c_c221d.update_program%TYPE,
    p_res_code    OUT VARCHAR2);

  -- 検収実績IF処理結果、処理ID, 処理日設定
  -- ■購買オーダ受入時に、成功/失敗にかかわらず呼び出される。投資予算の場合のみ
  PROCEDURE pr_set_res_code_of_l208d(
    p_ccn           IN  c_l208d.ccn%TYPE,
    p_order_no      IN  c_l208d.order_no%TYPE,
    p_in_res_code   IN  c_l208d.res_code%TYPE,
    p_proc_id       IN  c_l208d.proc_id%TYPE,
    p_user_id       IN  c_l208d.update_id%TYPE,
    p_program_id    IN  c_l208d.update_program%TYPE,
    p_out_res_code  OUT VARCHAR2);

  -- 発注依頼データ変換_投資予算IFプロジェクトコード取得（PRO-IV用）
  -- ■購買オーダ受入時に呼び出される。投資予算の場合のみ
  PROCEDURE pr_get_prj_code(
    p_ccn       IN  c_c221d.ccn%TYPE,
    p_order_no  IN  c_c221d.order_no%TYPE);

  -- 発注依頼データ変換_投資予算IFプロジェクトコード取得（PRO-IV用）
  -- ■購買オーダ受入時に呼び出される。投資予算の場合のみ
  FUNCTION fn_get_prj_code RETURN VARCHAR2;

END C_C5602Q;
/
CREATE OR REPLACE PACKAGE BODY GLOVIA.C_C5602Q AS

  -- グローバル定数
  c_program_name              CONSTANT VARCHAR2(8) := 'C_C5602Q';
  c_res_code_ok               CONSTANT VARCHAR2(1) := '0';        -- 処理結果：正常終了
  c_res_code_no_data          CONSTANT VARCHAR2(1) := '1';        -- 処理結果：処理対象データなし
  c_res_code_error            CONSTANT VARCHAR2(1) := '2';        -- 処理結果：異常終了
  c_glovia_null_string        CONSTANT VARCHAR2(1) := ' ';        -- 空値（Glovia.com仕様）
  c_glovia_null_number        CONSTANT NUMBER := 0.0;             -- 空値（Glovia.com仕様）
  c_glovia_yes                CONSTANT VARCHAR2(1) := 'Y';        -- YES（Glovia.com仕様）
  c_mas_loc_all               CONSTANT VARCHAR2(3) := 'ALL';      -- マスタLOC：全社
  c_upd_mode_add              CONSTANT VARCHAR2(1) := 'A';        -- 処理モード：追加
  c_rqt_src_workflow          CONSTANT VARCHAR2(1) := 'W';        -- 要求元：ワークフロー
  c_rqt_src_workflow_ibm      CONSTANT VARCHAR2(1) := 'T';        -- 要求元：ワークフロー(投資予算)
  c_code_key1_tegaki_item     CONSTANT VARCHAR2(30) := 'TEGAKI_ITEM';
                                                                  -- 手書伝票品目
  c_code_key1_tegaki_delv_loc CONSTANT VARCHAR2(30) := 'TEGAKI_DELV_LOC';
                                                                  -- 手書伝票品目ダミー納入場所
  c_code_key2_rep_delv_loc    CONSTANT VARCHAR2(2) := '01';       -- 代表納入場所
  c_code_key1_peve_project    CONSTANT VARCHAR2(12) := 'PEVE_PROJECT';
                                                                  -- PEVEプロジェクトコード
  c_po_type_mat_supply        CONSTANT VARCHAR2(1) := 'V';        -- PO種別：仕入先支給品
  c_po_type_separate          CONSTANT VARCHAR2(1) := 'S';        -- PO種別：その他
  c_bcr_type_cur              CONSTANT VARCHAR2(3) := 'CUR';      -- BCR種別：現在
  c_agc_mainte                CONSTANT VARCHAR2(4) := 'AGC5';     -- AGC：修理費
  c_max_future                CONSTANT DATE := TO_DATE('20991231', 'YYYYMMDD'); -- 最大未来
  c_max_past                  CONSTANT DATE := TO_DATE('18000101', 'YYYYMMDD'); -- 最大過去
  c_msg_cd_normal_end         CONSTANT VARCHAR2(5) := 'I0002';    -- メッセージCD：正常終了
  -- 2014-04-04 fw)ishiguro del-start v1.005
--c_msg_cd_emainte_error      CONSTANT VARCHAR2(5) := 'E0249';    -- メッセージCD：保全品エラー
  -- 2014-04-04 fw)ishiguro del-end
  c_msg_cd_budget_group_error CONSTANT VARCHAR2(5) := 'E0052';    -- メッセージCD：予算単位エラー
  c_msg_cd_conv_error         CONSTANT VARCHAR2(5) := 'E0245';    -- メッセージCD：変換エラー
  c_msg_cd_create_po_error    CONSTANT VARCHAR2(5) := 'E0060';    -- メッセージCD：PO作成エラー
  c_v603d_proc_line_max       CONSTANT NUMBER := 999;             -- [C_V603D]PROC_LINE最大値

  -- グローバル変数定義
  g_prj_code        c_c221d.prj_code%TYPE;        -- プロジェクトコード（fn_get_prj_code用）
  -- 2016-04-27 fw)ishiguro mod-start v2.002
--g_active_proc     CHAR(30);                     -- 実行中プロシジャ名
  g_active_proc     VARCHAR2(30);                 -- 実行中プロシジャ名
  g_active_info     VARCHAR2(256);                -- 処理中情報
  g_dbglog_filename VARCHAR2(50);                 -- デバグログファイル名
  -- 2016-04-27 fw)ishiguro mod-end

  -- 発注依頼データ全エラー設定
  PROCEDURE pr_set_v603d_error_all(
    p_proc_id     IN  c_c218d.proc_id%TYPE,
    p_user_id     IN  c_c218d.insert_id%TYPE,
    p_program_id  IN  c_c218d.insert_program%TYPE,
    p_ng_count    OUT NUMBER);

  -- 2016-04-27 fw)ishiguro add-start v2.002
  -- デバグログに出力
  PROCEDURE pr_debglog(
    p_ccn     IN  VARCHAR2,
    p_logmsg  IN  VARCHAR2);
  -- 2016-04-27 fw)ishiguro add-end

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 発注依頼データ変換
  概要   : ワークフローが用意した[発注依頼データ変換IF]から
           [購買オーダ登録、変更TKIF]を生成する。
           ■購買オーダ登録前に呼び出される。手書伝票、投資予算共用
  名前   : pr_make_v603d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_message_id  : IN  プロセスID
    p_user_id     : IN  ユーザID
    p_program_id  : IN  プログラムID
    p_ccn         : IN  会社コード
    p_commit_mode : IN  コミットモード（0: 全件、1: １件毎）
    p_res_code    : OUT 処理結果コード（0: 正常終了、1: データなし、2: 異常終了）
    p_ok_count    : OUT 正常件数
    p_ng_count    : OUT 異常件数
*******************************************************************************/
PROCEDURE pr_make_v603d(
  p_message_id    IN  c_v603d.message_id%TYPE,
  p_user_id       IN  c_v603d.insert_id%TYPE,
  p_program_id    IN  c_v603d.insert_program%TYPE,
  p_ccn           IN  c_v603d.pur_ccn%TYPE,
  p_commit_mode   IN  VARCHAR2,
  p_res_code      OUT VARCHAR2,
  p_ok_count      OUT NUMBER,
  p_ng_count      OUT NUMBER)
IS

  -- 自律型トランザクションを定義
  PRAGMA AUTONOMOUS_TRANSACTION;

  v_peve_date         DATE;                     -- 作業用peve業務日付
  -- 2016-04-25 fw)ishiguro add-start v2.002
  v_ins_count         NUMBER(4);                -- 作業用追加件数
  -- 2016-04-25 fw)ishiguro add-end
  v_proc_line_offset  NUMBER;                   -- 処理ラインオフセット

BEGIN

  -- 実行中プロシジャ名を退避、設定
  g_active_proc := 'pr_make_v603d';
  -- 2016-04-27 fw)ishiguro add-start v2.002
  g_active_info := NULL;
  -- 2016-04-27 fw)ishiguro add-end

  -- デフォールトの処理結果コードとしてデータなしを設定
  p_res_code := c_res_code_no_data;
  p_ok_count := 0;
  p_ng_count := 0;

  -- peve業務日付を取得
  v_peve_date := C_X9101Q.fn_get_peve_date(p_ccn);

  -- 指定されたプロセスIDに一致する[購買オーダ登録、変更TKIF]を削除
  DELETE
    FROM c_v603d v
   WHERE v.message_id = p_message_id;

  -- [発注依頼データ変換IF]から[購買オーダ登録、変更TKIF]を生成
  -- 2016-04-27 fw)ishiguro add-start v2.002
  g_active_info := '[発注依頼データ変換IF]から[購買オーダ登録、変更TKIF]を生成';
  -- 2016-04-27 fw)ishiguro add-end
  INSERT
    INTO c_v603d(
         message_id,              -- プロセスID
         proc_line,               -- プロセスライン
         upd_mode,                -- 処理モード
         pur_ccn,                 -- 購買会社コード
         po_num,                  -- 購買オーダー番号
         po_line,                 -- 購買オーダー明細番号
         po_del_num,              -- 購買オーダー納入明細番号
         delv_num,                -- 購買オーダー納入便番号
         mas_loc,                 -- マスタロケーション
         budget_group,            -- 予算単位
         buyer,                   -- バイヤー
         item,                    -- 品目
         revision,                -- 版数
         vendor,                  -- 仕入先コード
         pur_loc,                 -- 購買ロケーション
         um,                      -- 単位
         acm_qty,                 -- 収容数
         delv_loc,                -- 納入先ロケーション
         delv_bin,                -- 納入先棚
         qty_ord,                 -- オーダ数量
         reqd_date,               -- 納期
         unit_price,              -- 単価
         start_eff_date,          -- 有効期間開始日
         end_eff_date,            -- 有効期間終了日
         ord_amt,                 -- 金額
         date_placed,             -- 発注日
         comp_date,               -- 完了日
         closed_date,             -- クローズ日
         qty_rec,                 -- 受入数量
         remarks,                 -- 備考
         po_type,                 -- PO種別
         chg_div_new,             -- 最新注文書変更区分
         order_issue_no,          -- 注文書発行No
         order_issue_no_low,      -- 注文書発行No下部
         order_issue_no_branch,   -- 注文書発行No枝番
         reason_memo,             -- 変更理由
         po_chg_div,              -- PO変更区分
         order_rqt_id,            -- 注文依頼ID
         branch_no,               -- 枝番
         rqt_no,                  -- 見積依頼No
         ven_item,                -- 仕入先品目
         ven_revision,            -- 仕入先版数
         ven_item_description,    -- 仕入先品目説明
         prj_code,                -- プロジェクトコード
         agc,                     -- アカウントグループコード
         order_rqt_um,            -- 注文依頼単位
         maker,                   -- メーカー
         rqt_source,              -- 依頼元
         emainte,                 -- 保全品フラグ
         res_code,                -- 処理結果コード
         user_alpha1,             -- ユーザ英字１
         lock_date,               -- タイムスタンプ日付
         lock_time,               -- タイムスタンプ時刻
         insert_dtm,              -- データ登録日時
         insert_program,          -- データ登録プログラム
         insert_id,               -- データ登録ID
         update_dtm,              -- データ更新日時
         update_program,          -- データ更新プログラム
         update_id)               -- データ更新ID
  SELECT p_message_id,
         TO_CHAR(ROWNUM, 'FM000') AS proc_line,
         c_upd_mode_add,
         p_ccn AS pur_ccn,
         c_glovia_null_string AS po_num,
         c_glovia_null_string AS po_line,
         c_glovia_null_string AS po_del_num,
         c_glovia_null_string AS delv_num,
         q.mas_loc,
         q.budget_group,
         q.buyer,
         q.item,
         NVL(q.revision, c_glovia_null_string) AS revision,
         q.vendor,
         c_glovia_null_string AS pur_loc,
         -- 2014-05-23 fw)ishiguro mod-start v1.008
--       CASE
--         WHEN x2.ccn IS NULL THEN
--           q.order_rqt_um
--         ELSE
--           q.um
--       END AS um,
         q.um,
         -- 2014-05-23 fw)ishiguro mod-end
         -- 2014-05-19 fw)ishiguro mod-start v1.008
--       1 AS acm_qty,
         a.acm_qty,
         -- 2014-05-19 fw)ishiguro mod-end
         x.characters_short1 AS delv_loc,
         x.characters_short2 AS delv_bin,
         q.qty_ord,
         CASE
           WHEN q.reqd_date < v_peve_date THEN
             v_peve_date + 1
           ELSE
             q.reqd_date
         END AS reqd_date,
         q.unit_price,
         CASE
           WHEN x2.ccn IS NULL THEN
             iv.user_date
           ELSE
             -- 2014-05-21 fw)ishiguro mod-start v1.008
--           q.date_placed
             TRUNC(SYSDATE)
             -- 2014-05-21 fw)ishiguro mod-end
         END AS start_eff_date,
         CASE
           WHEN x2.ccn IS NULL THEN
             iv.iven_pd_date
           ELSE
             c_max_future
         END AS end_eff_date,
         q.ord_amt,
         -- 2014-05-21 fw)ishiguro mod-start v1.008
--       q.date_placed,
         NULL AS date_placed,
         -- 2014-05-21 fw)ishiguro mod-end
         NULL AS comp_date,
         NULL AS closed_date,
         c_glovia_null_number AS qty_rec,
         NVL(q.remarks, c_glovia_null_string) AS remarks,
         CASE q.mat_supply
           WHEN c_glovia_yes THEN
             c_po_type_mat_supply
           ELSE
             c_po_type_separate
         END AS po_type,
         c_glovia_null_string AS chg_div_new,
         c_glovia_null_string AS order_issue_no,
         c_glovia_null_string AS order_issue_no_low,
         c_glovia_null_number AS order_issue_no_branch,
         c_glovia_null_string AS reason_memo,
         c_glovia_null_string AS po_chg_div,
         q.order_rqt_id,
         q.branch_no,
         q.rqt_no,
         q.ven_item,
         c_glovia_null_string AS ven_revision,
         q.ven_item_description,
         NVL((
           SELECT SUBSTR(x3.code_key2, 1, 5)
             FROM c_x107d x3
            WHERE x3.ccn       = p_ccn
              AND x3.mas_loc   = c_mas_loc_all
              AND x3.code_key1 = c_code_key1_peve_project
              AND x3.characters_short1 = q.prj_code
              AND ROWNUM = 1),
           q.prj_code) AS prj_code,
         q.order_rqt_agc,
         q.order_rqt_um,
         q.maker,
         c_rqt_src_workflow AS rqt_source,
         CASE
           WHEN  q.item_agc = c_agc_mainte
             -- 2014-05-19 fw)ishiguro mod-start v1.008
--           AND EXISTS (
--                 SELECT *
--                   FROM c_a105d a
--                  WHERE a.ccn        = p_ccn
--                    AND a.item       = q.item
--                    AND a.revision   = q.revision
--                    AND a.direct_div = c_glovia_null_string)
             AND a.direct_div = c_glovia_null_string
             -- 2014-05-19 fw)ishiguro mod-end
             AND EXISTS (
                   SELECT *
                     FROM bom b
                    WHERE b.ccn      = p_ccn
                      AND b.bcr_type = c_bcr_type_cur
                      AND b.item     = q.item
                      AND b.revision = q.revision
                      AND b.bcr_alt  = c_glovia_null_string
                      AND b.alt_comp = c_glovia_null_string
                      AND b.comp_qty > 0
                      AND q.reqd_date
                            BETWEEN NVL(b.effbeg, c_max_past)
                                AND NVL(b.effend, c_max_future))
           THEN
             c_glovia_yes
           ELSE
             c_glovia_null_string
         END AS emainte,
         -- 2014-05-06 fw)ishiguro mod-start v1.007
--       c_glovia_null_string AS res_code,
         NVL((
           SELECT c_glovia_null_string
             FROM c_x113d x4
            WHERE x4.ccn          = p_ccn
              AND x4.budget_group = q.budget_group),
           c_msg_cd_budget_group_error) AS res_code,
         -- 2014-05-06 fw)ishiguro mod-end
         CASE
           WHEN x2.ccn IS NULL THEN
             c_glovia_null_string
           ELSE
             c_glovia_yes
         END AS user_alpha1,
         TRUNC(SYSDATE) AS lock_date,
         TO_CHAR(SYSDATE, 'HH24MISS') AS lock_time,
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') AS insert_dtm,
         p_program_id AS insert_program,
         p_user_id AS insert_id,
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') AS update_dtm,
         p_program_id AS update_program,
         p_user_id AS update_id
    FROM (
           SELECT c.mas_loc,
                  c.budget_group,
                  c.buyer,
                  c.item,
                  c.revision,
                  c.vendor,
                  i.agc AS item_agc,
                  i.buy_um AS um,
                  i.mat_supply,
                  c.qty_ord,
                  c.reqd_date,
                  c.unit_price,
                  c.ord_amt,
                  -- 2014-05-21 fw)ishiguro del-start v1.008
--                c.date_placed,
                  -- 2014-05-21 fw)ishiguro del-end
                  c.remarks,
                  c.order_rqt_id,
                  c.rqt_no,
                  c.branch_no,
                  c.ven_item,
                  c.ven_item_description,
                  c.prj_code,
                  c.agc AS order_rqt_agc,
                  c.um AS order_rqt_um,
                  c.maker,
                  MIN(j.iven_pd_date) AS iven_pd_date
             FROM c_c218d c
            INNER JOIN item_ccn i
               ON i.ccn      = p_ccn
              AND i.item     = c.item
              AND i.revision = c.revision
             LEFT JOIN iven_pd j
               ON j.ccn           = p_ccn
              AND j.item          = c.item
              AND j.revision      = c.revision
              AND j.vendor        = c.vendor
              AND j.pur_loc       = i.pur_loc
              AND j.iven_pd_date >= c.reqd_date
            -- 2014-12-02 fw)ishiguro mod-start v1.009
--          WHERE RTRIM(c.res_code, ' ') IS NULL  -- 処理結果コードが空のエントリが対象
            WHERE c.proc_date IS NULL   -- 処理日付が空のエントリが対象
            -- 2014-12-02 fw)ishiguro mod-end
            -- 2015-10-08 fw) SHIGEMATHU ADD-START
              AND c.qty_ord > 0         --!■オーダ数がゼロのエントリは未処理で残る。
            -- 2015-10-08 fw) SHIGEMATHU ADD-END
              AND ROWNUM <= c_v603d_proc_line_max
            GROUP BY c.mas_loc,
                     c.budget_group,
                     c.buyer,
                     c.item,
                     c.revision,
                     c.vendor,
                     i.agc,
                     i.buy_um,
                     i.mat_supply,
                     c.qty_ord,
                     c.reqd_date,
                     c.unit_price,
                     c.ord_amt,
                     -- 2014-05-21 fw)ishiguro del-start v1.008
--                   c.date_placed,
                     -- 2014-05-21 fw)ishiguro del-end
                     c.remarks,
                     c.order_rqt_id,
                     c.rqt_no,
                     c.branch_no,
                     c.ven_item,
                     c.ven_item_description,
                     c.prj_code,
                     c.agc,
                     c.um,
                     c.maker
            ORDER BY c.order_rqt_id ASC,
                     c.branch_no ASC
         ) q
   -- 2014-05-19 fw)ishiguro add-start v1.008
   INNER JOIN c_a105d a
      ON a.ccn      = p_ccn
     AND a.item     = q.item
     AND a.revision = q.revision
   -- 2014-05-19 fw)ishiguro add-end
   INNER JOIN c_x107d x
      ON x.ccn       = p_ccn
     AND x.mas_loc   = q.mas_loc
     AND x.code_key1 = c_code_key1_tegaki_delv_loc
     AND x.code_key2 = c_code_key2_rep_delv_loc
    LEFT JOIN c_x107d x2
      ON x2.ccn       = p_ccn
     AND x2.mas_loc   = c_mas_loc_all
     AND x2.code_key1 = c_code_key1_tegaki_item
     AND x2.characters_short1 = q.item
     AND x2.characters_short2 = c_glovia_yes      -- 繰返品非在庫品フラグ
    LEFT JOIN iven_pq iv
      ON iv.ccn          = p_ccn
     AND iv.item         = q.item
     AND iv.revision     = q.revision
     AND iv.vendor       = q.vendor
     AND iv.pur_loc      = c_glovia_null_string
     AND iv.iven_pd_date = q.iven_pd_date
     AND iv.iven_pq_qty  = 0;

  -- 2016-04-25 fw)ishiguro add-start v2.002
  v_ins_count := SQL%ROWCOUNT;

  COMMIT;
  -- 2016-04-25 fw)ishiguro add-end

  -- 2016-04-25 fw)ishiguro mod-start v2.002
--IF SQL%ROWCOUNT >= 1 THEN
  IF v_ins_count >= 1 THEN
  -- 2016-04-25 fw)ishiguro mod-end
    -- １件以上登録した場合

    -- 正常終了、正常件数を設定
    -- ■ここでは予算単位エラーは正常終了と計数するが、
    --   注文No.設定のときに正しく異常終了と計数している。
    p_res_code := c_res_code_ok;
    -- 2016-04-25 fw)ishiguro mod-start v2.002
--  p_ok_count := SQL%ROWCOUNT;
    p_ok_count := v_ins_count;
    -- 2016-04-25 fw)ishiguro mod-end

    -- 2016-04-25 fw)ishiguro mod-start v2.002
--  -- [発注依頼データ変換IF]に処理ID, 処理日時を設定
--  MERGE
--   INTO c_c218d c
--  USING (
--          SELECT v.order_rqt_id,
--                 v.branch_no,
--                 -- 2014-12-02 fw)ishiguro add-start v1.009
--                 CASE
--                   WHEN v.res_code = c_glovia_null_string THEN
--                     SYSDATE
--                   ELSE
--                     NULL
--                 END AS proc_date,
--                 -- 2014-12-02 fw)ishiguro add-end
--                 p_message_id AS proc_id
--            FROM c_v603d v
--           WHERE v.message_id = p_message_id
--           ORDER BY v.proc_line ASC
--        ) v
--     ON (
--              c.order_rqt_id = v.order_rqt_id
--          AND c.branch_no    = v.branch_no
--        )
--   WHEN MATCHED THEN
--          UPDATE
--             SET proc_id        = v.proc_id,
--                 -- 2014-12-02 fw)ishiguro mod-start v1.009
--                 proc_date      = SYSDATE,
--                 proc_date      = v.proc_date,
--                 -- 2014-12-02 fw)ishiguro mod-end
--                 lock_date      = TRUNC(SYSDATE),
--                 lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
--                 update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
--                 update_program = p_program_id,
--                 update_id      = p_user_id;
    -- ■DEAD-LOCKを避けるために、1件単位のCOMMITに変更
    g_active_info := '[発注依頼データ変換IF]に正常終了、正常件数を設定';
    DECLARE
      CURSOR cur_v603d IS
        SELECT v.order_rqt_id,
               v.branch_no,
               CASE
                 WHEN v.res_code = c_glovia_null_string THEN
                   SYSDATE
                 ELSE
                   NULL
               END AS proc_date,
               p_message_id AS proc_id
          FROM c_v603d v
         WHERE v.message_id = p_message_id
         ORDER BY v.proc_line ASC;
    BEGIN
      FOR rec IN cur_v603d LOOP
        UPDATE c_c218d c
           SET proc_id        = rec.proc_id,
               proc_date      = rec.proc_date,
               lock_date      = TRUNC(SYSDATE),
               lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
               update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
               update_program = p_program_id,
               update_id      = p_user_id
         WHERE c.order_rqt_id = rec.order_rqt_id
           AND c.branch_no    = rec.branch_no;
        COMMIT;
      END LOOP;
    END;
    -- 2016-04-25 fw)ishiguro mod-end

  END IF;

  -- [発注依頼データ変換IF]の処理件数を処理ラインのオフセットに設定
  v_proc_line_offset := p_ok_count;
  -- [発注依頼データ変換_投資予算IF]から[購買オーダ登録、変更TKIF]を生成
  -- 2016-04-27 fw)ishiguro add-start v2.002
  g_active_info := '[発注依頼データ変換_投資予算IF]から[購買オーダ登録、変更TKIF]を生成';
  -- 2016-04-27 fw)ishiguro add-end
  INSERT
    INTO c_v603d(
         message_id,              -- プロセスID
         proc_line,               -- プロセスライン
         upd_mode,                -- 処理モード
         pur_ccn,                 -- 購買会社コード
         po_num,                  -- 購買オーダー番号
         po_line,                 -- 購買オーダー明細番号
         po_del_num,              -- 購買オーダー納入明細番号
         delv_num,                -- 購買オーダー納入便番号
         mas_loc,                 -- マスタロケーション
         budget_group,            -- 予算単位
         buyer,                   -- バイヤー
         item,                    -- 品目
         revision,                -- 版数
         vendor,                  -- 仕入先コード
         pur_loc,                 -- 購買ロケーション
         um,                      -- 単位
         acm_qty,                 -- 収容数
         delv_loc,                -- 納入先ロケーション
         delv_bin,                -- 納入先棚
         qty_ord,                 -- オーダ数量
         reqd_date,               -- 納期
         unit_price,              -- 単価
         start_eff_date,          -- 有効期間開始日
         end_eff_date,            -- 有効期間終了日
         ord_amt,                 -- 金額
         date_placed,             -- 発注日
         comp_date,               -- 完了日
         closed_date,             -- クローズ日
         qty_rec,                 -- 受入数量
         remarks,                 -- 備考
         po_type,                 -- PO種別
         chg_div_new,             -- 最新注文書変更区分
         order_issue_no,          -- 注文書発行No
         order_issue_no_low,      -- 注文書発行No下部
         order_issue_no_branch,   -- 注文書発行No枝番
         reason_memo,             -- 変更理由
         po_chg_div,              -- PO変更区分
         order_rqt_id,            -- 注文依頼ID
         branch_no,               -- 枝番
         rqt_no,                  -- 見積依頼No
         ven_item,                -- 仕入先品目
         ven_revision,            -- 仕入先版数
         ven_item_description,    -- 仕入先品目説明
         prj_code,                -- プロジェクトコード
         agc,                     -- アカウントグループコード
         order_rqt_um,            -- 注文依頼単位
         maker,                   -- メーカー
         rqt_source,              -- 依頼元
         emainte,                 -- 保全品フラグ
         res_code,                -- 処理結果コード
         user_alpha1,             -- ユーザ英字１
         lock_date,               -- タイムスタンプ日付
         lock_time,               -- タイムスタンプ時刻
         insert_dtm,              -- データ登録日時
         insert_program,          -- データ登録プログラム
         insert_id,               -- データ登録ID
         update_dtm,              -- データ更新日時
         update_program,          -- データ更新プログラム
         update_id)               -- データ更新ID
  SELECT p_message_id,
         TO_CHAR(ROWNUM + v_proc_line_offset, 'FM000') AS proc_line,
         c_upd_mode_add,
         p_ccn AS pur_ccn,
         c_glovia_null_string AS po_num,
         c_glovia_null_string AS po_line,
         c_glovia_null_string AS po_del_num,
         c_glovia_null_string AS delv_num,
         q.mas_loc,
         q.budget_group,
         q.buyer,
         q.item,
         NVL(q.item_revision, c_glovia_null_string) AS revision,
         q.vendor,
         c_glovia_null_string AS pur_loc,
         q.um,
         a.acm_qty,
         x.characters_short1 AS delv_loc,
         x.characters_short2 AS delv_bin,
         q.qty_ord,
         CASE
           WHEN q.delv_date < v_peve_date THEN
             v_peve_date + 1
           ELSE
             q.delv_date
         END AS reqd_date,
         q.unit_price,
         TRUNC(SYSDATE) AS start_eff_date,
         c_max_future AS end_eff_date,
         q.ord_amt,
         NULL AS date_placed,
         NULL AS comp_date,
         NULL AS closed_date,
         c_glovia_null_number AS qty_rec,
         NVL(q.remarks, c_glovia_null_string) AS remarks,
         c_po_type_separate AS po_type,
         c_glovia_null_string AS chg_div_new,
         c_glovia_null_string AS order_issue_no,
         c_glovia_null_string AS order_issue_no_low,
         c_glovia_null_number AS order_issue_no_branch,
         c_glovia_null_string AS reason_memo,
         c_glovia_null_string AS po_chg_div,
         q.order_rqt_id,
         q.branch_no,
         q.rqt_no,
        -- 2016-03-23 cr)ishiguro mod-start
--       q.ven_item,
--       c_glovia_null_string AS ven_revision,
--       q.ven_item_description,
--       NVL((
--         SELECT SUBSTR(x3.code_key2, 1, 5)
--           FROM c_x107d x3
--          WHERE x3.ccn       = p_ccn
--            AND x3.mas_loc   = c_mas_loc_all
--            AND x3.code_key1 = c_code_key1_peve_project
--            AND x3.characters_short1 = q.prj_code
--            AND ROWNUM = 1),
--         q.prj_code) AS prj_code,
--       q.order_rqt_agc,
--       q.order_rqt_um,
--       q.maker,
         c_glovia_null_string AS ven_item,
         c_glovia_null_string AS ven_revision,
         c_glovia_null_string AS ven_item_description,
         c_glovia_null_string AS prj_code,
         c_glovia_null_string AS order_rqt_agc,
         c_glovia_null_string AS order_rqt_um,
         c_glovia_null_string AS maker,
        -- 2016-03-23 cr)ishiguro mod-end
         c_rqt_src_workflow_ibm AS rqt_source,
         c_glovia_null_string AS emainte,
         NVL((
           SELECT c_glovia_null_string
             FROM c_x113d x4
            WHERE x4.ccn          = p_ccn
              AND x4.budget_group = q.budget_group),
           c_msg_cd_budget_group_error) AS res_code,
         c_glovia_null_string AS user_alpha1,
         TRUNC(SYSDATE) AS lock_date,
         TO_CHAR(SYSDATE, 'HH24MISS') AS lock_time,
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') AS insert_dtm,
         p_program_id AS insert_program,
         p_user_id AS insert_id,
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') AS update_dtm,
         p_program_id AS update_program,
         p_user_id AS update_id
    FROM (
           SELECT c.mas_loc,
                  c.budget_group,
                  c.buyer,
                  c.item,
                  c.item_revision,
                  c.vendor,
                  i.agc AS item_agc,
                  i.buy_um AS um,
                  i.mat_supply,
                  c.qty_ord,
                  c.delv_date,
                  c.unit_price,
                  c.ord_amt,
                  substrb(c.remarks,1,20) as remarks,
                  c.order_rqt_id,
                  c.rqt_no,
                  c.branch_no,
                  c.ven_item,
                  c.ven_item_description,
                  c.prj_code,
                  c.agc AS order_rqt_agc,
                  c.um AS order_rqt_um,
                  c.maker
             FROM c_c221d c
            INNER JOIN item_ccn i
               ON i.ccn      = p_ccn
              AND i.item     = c.item
              AND i.revision = c.item_revision
            WHERE c.proc_date IS NULL   -- 処理日付が空のエントリが対象
              AND c.qty_ord > 0         --!■オーダ数がゼロのエントリは未処理で残る。
              AND ROWNUM <= c_v603d_proc_line_max - v_proc_line_offset
            ORDER BY c.order_rqt_id ASC,
                     c.branch_no ASC
         ) q
   INNER JOIN c_a105d a
      ON a.ccn      = p_ccn
     AND a.item     = q.item
     AND a.revision = q.item_revision
   INNER JOIN c_x107d x
      ON x.ccn       = p_ccn
     AND x.mas_loc   = q.mas_loc
     AND x.code_key1 = c_code_key1_tegaki_delv_loc
     AND x.code_key2 = c_code_key2_rep_delv_loc;

  -- 2016-04-26 fw)ishiguro add-start v2.002
  v_ins_count := SQL%ROWCOUNT;

  COMMIT;
  -- 2016-04-26 fw)ishiguro add-end

  -- 2016-04-25 fw)ishiguro mod-start v2.002
--IF SQL%ROWCOUNT >= 1 THEN
  IF v_ins_count >= 1 THEN
  -- 2016-04-25 fw)ishiguro mod-end
    -- １件以上登録した場合

    -- 正常終了、正常件数を設定
    -- ■ここでは予算単位エラーは正常終了と計数するが、
    --   注文No.設定のときに正しく異常終了と計数している。
    p_res_code := c_res_code_ok;
    -- 2016-04-26 fw)ishiguro mod-start v2.002
--  p_ok_count := SQL%ROWCOUNT + v_proc_line_offset;
    p_ok_count := v_ins_count + v_proc_line_offset;
    -- 2016-04-26 fw)ishiguro mod-end

    -- [発注依頼データ変換_投資予算IF]に処理ID, 処理日時を設定
    -- 2016-04-25 fw)ishiguro mod-start v2.002
--  MERGE
--   INTO c_c221d c
--  USING (
--          SELECT v.order_rqt_id,
--                 v.branch_no,
--                 CASE
--                   WHEN v.res_code = c_glovia_null_string THEN
--                     SYSDATE
--                   ELSE
--                     NULL
--                 END AS proc_date,
--                 p_message_id AS proc_id
--            FROM c_v603d v
--           WHERE v.message_id = p_message_id
--             AND v.proc_line > v_proc_line_offset
--           ORDER BY v.proc_line ASC
--        ) v
--     ON (
--              c.order_rqt_id = v.order_rqt_id
--          AND c.branch_no    = v.branch_no
--        )
--   WHEN MATCHED THEN
--          UPDATE
--             SET proc_id        = v.proc_id,
--                 proc_date      = v.proc_date,
--                 lock_date      = TRUNC(SYSDATE),
--                 lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
--                 update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
--                 update_program = p_program_id,
--                 update_id      = p_user_id;
    -- ■DEAD-LOCKを避けるために、1件単位のCOMMITに変更
    g_active_info := '[発注依頼データ変換_投資予算IF]に正常終了、正常件数を設定';
    DECLARE
      CURSOR cur_v603d IS
        SELECT v.order_rqt_id,
               v.branch_no,
               CASE
                 WHEN v.res_code = c_glovia_null_string THEN
                   SYSDATE
                 ELSE
                   NULL
               END AS proc_date,
  -- 2016-10-20 fw)Shige mod-start v2.003
               v.res_code,
               v.reqd_date,
  -- 2016-10-20 fw)Shige mod-end
               p_message_id AS proc_id
          FROM c_v603d v
         WHERE v.message_id = p_message_id
           AND v.proc_line > v_proc_line_offset
         ORDER BY v.proc_line ASC;
    BEGIN
      FOR rec IN cur_v603d LOOP
        UPDATE c_c221d c
           SET proc_id        = rec.proc_id,
               proc_date      = rec.proc_date,
  -- 2016-10-20 fw)Shige mod-start v2.003
             user_date      = CASE rec.res_code
                                WHEN c_glovia_null_string THEN
                                  CASE
                                    WHEN rec.reqd_date > c.check_date THEN
                                      rec.reqd_date
                                    ELSE
                                      c.check_date
                                    END
                                ELSE
                                  NULL
                              END,
  -- 2016-10-20 fw)Shige mod-end
               lock_date      = TRUNC(SYSDATE),
               lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
               update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
               update_program = p_program_id,
               update_id      = p_user_id
         WHERE c.order_rqt_id = rec.order_rqt_id
           AND c.branch_no    = rec.branch_no;
        COMMIT;
      END LOOP;
    END;
    -- 2016-04-25 fw)ishiguro mod-end

  END IF;

  -- 2016-04-27 fw)ishiguro mod-start v2.002
--COMMIT;
  g_active_info := NULL;
  -- 2016-04-27 fw)ishiguro mod-end

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 2016-04-27 fw)ishiguro add-start v2.002
    -- ■SQL例外の内容をデバグログに出力
    pr_debglog(p_ccn, SQLERRM);
    -- 2016-04-27 fw)ishiguro add-end

    ROLLBACK;

    -- 2016-04-25 fw)ishiguro add-start v2.002
    BEGIN

      p_ok_count := 0;
    -- 2016-04-25 fw)ishiguro add-end

      -- 発注依頼データ全エラー設定
      pr_set_v603d_error_all(p_message_id, p_user_id, p_program_id, p_ng_count);

    -- 2016-04-27 fw)ishiguro add-start v2.002
      -- [購買オーダ登録、変更TKIF]を削除
      DELETE
        FROM c_v603d v
       WHERE v.message_id = p_message_id;
      COMMIT;

    EXCEPTION

      WHEN OTHERS THEN

        -- ■SQL例外の内容をデバグログに出力
        pr_debglog(p_ccn, SQLERRM);

        ROLLBACK;

    END;

    g_active_info := NULL;
    -- 2016-04-27 fw)ishiguro add-end

    -- 異常終了を設定
    p_res_code := c_res_code_error;

    RETURN;

END pr_make_v603d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 発注依頼データ全エラー設定
  概要   : ワークフローが用意した全[発注依頼データ変換IF]に処理結果コード
           「E0245」を設定する。（処理結果コードが空のエントリが対象）
           ■ローカルPROCEDURE
  名前   : pr_set_v603d_error_all
--------------------------------------------------------------------------------
  パラメタ一覧
    p_proc_id    : IN  処理ID
    p_user_id    : IN  ユーザID
    p_program_id : IN  プログラムID
    p_ng_count   : OUT 異常件数
*******************************************************************************/
PROCEDURE pr_set_v603d_error_all(
  p_proc_id     IN  c_c218d.proc_id%TYPE,
  p_user_id     IN  c_c218d.insert_id%TYPE,
  p_program_id  IN  c_c218d.insert_program%TYPE,
  p_ng_count    OUT NUMBER)
IS

BEGIN

  -- 実行中プロシジャ名を退避、設定
  g_active_proc := 'pr_set_v603d_error_all';

  p_ng_count := 0;

  -- [発注依頼データ変換IF]にエラーメッセージコード「E0245」を設定
  -- 2016-04-25 fw)ishiguro mod-start v2.002
--UPDATE c_c218d c
--   SET res_code       = c_msg_cd_conv_error,
--       proc_id        = p_proc_id,
--       -- 2015-02-13 fw)ishiguro del-start v1.010
--       proc_date      = SYSDATE,
--       -- 2015-02-13 fw)ishiguro del-end
--       lock_date      = TRUNC(SYSDATE),
--       lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
--       update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
--       update_program = p_program_id,
--       update_id      = p_user_id
-- -- 2014-12-02 fw)ishiguro mod-start v1.009
-- WHERE RTRIM(c.res_code, ' ') IS NULL   -- 処理結果コードが空のエントリが対象
-- WHERE c.proc_date IS NULL  -- 処理日付が空のエントリが対象
-- -- 2014-12-02 fw)ishiguro mod-end
--   AND ROWNUM <= c_v603d_proc_line_max;

--p_ng_count := SQL%ROWCOUNT;
  -- ■DEAD-LOCKを避けるために、1件単位のCOMMITに変更
  g_active_info := '[発注依頼データ変換IF]にエラーメッセージコード「E0245」を設定';
  DECLARE
    CURSOR cur_c218d IS
      SELECT c.order_rqt_id,
             c.branch_no
        FROM c_c218d c
       WHERE ( c.proc_date IS NULL      -- 処理日付が空のエントリ、または、
           OR  c.proc_id = p_proc_id )  -- 処理IDが一致するエントリが対象
         AND ROWNUM <= c_v603d_proc_line_max;
  BEGIN
    FOR rec IN cur_c218d LOOP
      UPDATE c_c218d c
         SET res_code       = c_msg_cd_conv_error,
             proc_id        = p_proc_id,
             proc_date      = NULL,
             lock_date      = TRUNC(SYSDATE),
             lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
             update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
             update_program = p_program_id,
             update_id      = p_user_id
       WHERE c.order_rqt_id = rec.order_rqt_id
         AND c.branch_no    = rec.branch_no;
      COMMIT;
      p_ng_count := p_ng_count + 1;
    END LOOP;
  END;
  -- 2016-04-25 fw)ishiguro mod-end

  -- [発注依頼データ変換_投資予算IF]にエラーメッセージコード「E0245」を設定
  -- 2016-04-26 fw)ishiguro mod-start v2.002
--UPDATE c_c221d c
--   SET res_code       = c_msg_cd_conv_error,
--       proc_id        = p_proc_id,
--       lock_date      = TRUNC(SYSDATE),
--       lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
--       update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
--       update_program = p_program_id,
--       update_id      = p_user_id
-- WHERE c.proc_date IS NULL  -- 処理日付が空のエントリが対象
--   AND ROWNUM <= c_v603d_proc_line_max - p_ng_count;

--p_ng_count := p_ng_count + SQL%ROWCOUNT;

--COMMIT;
  -- ■DEAD-LOCKを避けるために、1件単位のCOMMITに変更
  g_active_info := '[発注依頼データ変換_投資予算IF]にエラーメッセージコード「E0245」を設定';
  DECLARE
    CURSOR cur_c221d IS
      SELECT c.order_rqt_id,
             c.branch_no
        FROM c_c221d c
       WHERE ( c.proc_date IS NULL      -- 処理日付が空のエントリ、または、
           OR  c.proc_id = p_proc_id )  -- 処理IDが一致するエントリが対象
         AND ROWNUM <= c_v603d_proc_line_max - p_ng_count;
  BEGIN
    FOR rec IN cur_c221d LOOP
      UPDATE c_c221d c
         SET res_code       = c_msg_cd_conv_error,
             proc_id        = p_proc_id,
             proc_date      = NULL,
             lock_date      = TRUNC(SYSDATE),
             lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
             update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
             update_program = p_program_id,
             update_id      = p_user_id
       WHERE c.order_rqt_id = rec.order_rqt_id
         AND c.branch_no    = rec.branch_no;
      COMMIT;
      p_ng_count := p_ng_count + 1;
    END LOOP;
  END;
  -- 2016-04-26 fw)ishiguro mod-end

  RETURN;

-- 2016-04-25 fw)ishiguro del-start v2.002
--EXCEPTION

--WHEN OTHERS THEN

--  ROLLBACK;

--  RETURN;
-- 2016-04-25 fw)ishiguro del-end

END pr_set_v603d_error_all;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 発注依頼データ注文No.設定
  概要   : W/Fが用意した[発注依頼データ変換IF]に注文No.および処理結果コードを
           設定する。購買オーダ作成/失敗件数を取得し、
           [購買オーダ登録、変更TKIF]を削除する。
           ■購買オーダ登録後に、成功/失敗にかかわらず呼び出される。手書伝票、
             投資予算共用
  名前   : pr_set_order_no
--------------------------------------------------------------------------------
  パラメタ一覧
    p_message_id : IN  プロセスID
    p_user_id    : IN  ユーザID
    p_program_id : IN  プログラムID
    p_ok_count   : OUT 購買オーダ作成件数（正常件数）
    p_ng_count   : OUT 購買オーダ作成失敗件数（異常件数）
*******************************************************************************/
PROCEDURE pr_set_order_no(
  p_message_id  IN  c_v603d.message_id%TYPE,
  p_user_id     IN  c_c218d.insert_id%TYPE,
  p_program_id  IN  c_c218d.insert_program%TYPE,
  p_ok_count    OUT NUMBER,
  p_ng_count    OUT NUMBER)
IS

  -- 自律型トランザクションを定義
  PRAGMA AUTONOMOUS_TRANSACTION;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  g_active_proc := 'pr_set_order_no';

  p_ok_count := 0;
  p_ng_count := 0;

  -- [発注依頼データ変換IF]に注文No.および処理結果コードを設定
  -- 2016-04-27 fw)ishiguro mod-start v2.002
--MERGE
-- INTO c_c218d c
--USING (
--        SELECT v.order_rqt_id,
--               v.branch_no,
--               v.po_num,
--               -- 2014-05-21 fw)ishiguro mod-start v1.008
--               v.res_code
--               v.res_code,
--               h.date_placed
--               -- 2014-05-21 fw)ishiguro mod-end
--          FROM c_v603d v
--          -- 2014-05-21 fw)ishiguro add-start v1.008
--          LEFT JOIN po_hdr h
--            ON h.pur_ccn = v.pur_ccn
--           AND h.po_num  = v.po_num
--          -- 2014-05-21 fw)ishiguro add-end
--         WHERE v.message_id = p_message_id
--         ORDER BY v.proc_line ASC
--      ) v
--   ON (
--            c.order_rqt_id = v.order_rqt_id
--        AND c.branch_no    = v.branch_no
--      )
-- WHEN MATCHED THEN
--        UPDATE
--           SET order_no       = v.po_num,
--               res_code       = v.res_code,
--               -- 2014-05-21 fw)ishiguro add-start v1.008
--               date_placed    = v.date_placed,
--               -- 2014-05-21 fw)ishiguro add-end
--               -- 2015-02-13 fw)ishiguro add-start v1.010
--               proc_date      = CASE v.res_code
--                                  WHEN c_msg_cd_normal_end THEN
--                                    c.proc_date
--                                  ELSE
--                                    NULL
--                                END,
--               -- 2015-02-13 fw)ishiguro add-end
--               lock_date      = TRUNC(SYSDATE),
--               lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
--               update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
--               update_program = p_program_id,
--               update_id      = p_user_id;
  -- ■DEAD-LOCKを避けるために、1件単位のCOMMITに変更
  g_active_info := '[発注依頼データ変換IF]に注文No.および処理結果コードを設定';
  DECLARE
    CURSOR cur_v603d IS
      SELECT v.order_rqt_id,
             v.branch_no,
             v.po_num,
             v.res_code,
             h.date_placed
        FROM c_v603d v
        LEFT JOIN po_hdr h
          ON h.pur_ccn = v.pur_ccn
         AND h.po_num  = v.po_num
       WHERE v.message_id = p_message_id
         AND v.rqt_source = c_rqt_src_workflow
       ORDER BY v.proc_line ASC;
  BEGIN
    FOR rec IN cur_v603d LOOP
      UPDATE c_c218d c
         SET order_no       = rec.po_num,
             res_code       = rec.res_code,
             date_placed    = rec.date_placed,
             proc_date      = CASE rec.res_code
                                WHEN c_msg_cd_normal_end THEN
                                  c.proc_date
                                ELSE
                                  NULL
                              END,
             lock_date      = TRUNC(SYSDATE),
             lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
             update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
             update_program = p_program_id,
             update_id      = p_user_id
       WHERE c.order_rqt_id = rec.order_rqt_id
         AND c.branch_no    = rec.branch_no;
      COMMIT;
    END LOOP;
  END;
  -- 2016-04-27 fw)ishiguro mod-end

  -- [発注依頼データ変換_投資予算IF]に注文No.および処理結果コードを設定
  -- 2016-04-27 fw)ishiguro mod-start v2.002
--MERGE
-- INTO c_c221d c
--USING (
--        SELECT v.order_rqt_id,
--               v.branch_no,
--               v.po_num,
--               v.res_code,
--               h.date_placed
--          FROM c_v603d v
--          LEFT JOIN po_hdr h
--            ON h.pur_ccn = v.pur_ccn
--           AND h.po_num  = v.po_num
--         WHERE v.message_id = p_message_id
--           AND v.rqt_source = c_rqt_src_workflow_ibm
--         ORDER BY v.proc_line ASC
--      ) v
--   ON (
--            c.order_rqt_id = v.order_rqt_id
--        AND c.branch_no    = v.branch_no
--      )
-- WHEN MATCHED THEN
--        UPDATE
--           SET order_no       = v.po_num,
--               res_code       = v.res_code,
--               date_placed    = v.date_placed,
--               proc_date      = CASE v.res_code
--                                  WHEN c_msg_cd_normal_end THEN
--                                    c.proc_date
--                                  ELSE
--                                    NULL
--                                END,
--               lock_date      = TRUNC(SYSDATE),
--               lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
--               update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
--               update_program = p_program_id,
--               update_id      = p_user_id;
  -- ■DEAD-LOCKを避けるために、1件単位のCOMMITに変更
  g_active_info := '[発注依頼データ変換_投資予算IF]に注文No.および処理結果コードを設定';
  DECLARE
    CURSOR cur_v603d IS
      SELECT v.order_rqt_id,
             v.branch_no,
             v.po_num,
             v.res_code,
             h.date_placed
        FROM c_v603d v
        LEFT JOIN po_hdr h
          ON h.pur_ccn = v.pur_ccn
         AND h.po_num  = v.po_num
       WHERE v.message_id = p_message_id
         AND v.rqt_source = c_rqt_src_workflow_ibm
       ORDER BY v.proc_line ASC;
  BEGIN
    FOR rec IN cur_v603d LOOP
      UPDATE c_c221d c
         SET order_no       = rec.po_num,
             res_code       = rec.res_code,
             date_placed    = rec.date_placed,
             proc_date      = CASE rec.res_code
                                WHEN c_msg_cd_normal_end THEN
                                  c.proc_date
                                ELSE
                                  NULL
                              END,
             lock_date      = TRUNC(SYSDATE),
             lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
             update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
             update_program = p_program_id,
             update_id      = p_user_id
       WHERE c.order_rqt_id = rec.order_rqt_id
         AND c.branch_no    = rec.branch_no;
      COMMIT;
    END LOOP;
  END;
  -- 2016-04-27 fw)ishiguro mod-end

  -- 購買オーダ作成/失敗件数を取得
  -- 2016-04-27 fw)ishiguro add-start v2.002
  g_active_info := '購買オーダ作成/失敗件数を取得';
  -- 2016-04-27 fw)ishiguro add-end
  SELECT SUM(CASE v.res_code WHEN c_msg_cd_normal_end THEN 1 ELSE 0 END)
           AS ok_count,
         SUM(CASE v.res_code WHEN c_msg_cd_normal_end THEN 0 ELSE 1 END)
           AS ng_count
    INTO p_ok_count,
         p_ng_count
    FROM c_v603d v
   WHERE v.message_id = p_message_id
     AND v.res_code  != c_glovia_null_string;

  -- [購買オーダ登録、変更TKIF]を削除
  DELETE
    FROM c_v603d v
   WHERE v.message_id = p_message_id;

  COMMIT;

  -- 2016-04-27 fw)ishiguro add-start v2.002
  g_active_info := NULL;
  -- 2016-04-27 fw)ishiguro add-end

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 2016-04-27 fw)ishiguro add-start v2.002
    -- ■SQL例外の内容をデバグログに出力
    pr_debglog('PEVE', SQLERRM);
    -- 2016-04-27 fw)ishiguro add-end

    ROLLBACK;

    RETURN;

END pr_set_order_no;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 発注振分情報追加
  概要   : [発注依頼データ変換_投資予算IF]から[購買オーダ登録、変更TKIF]に
           登録したレコードを発注振分情報に追加する。
           ■購買オーダ登録成功時に呼び出される。投資予算の場合のみ
  名前   : pr_add_l209d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_message_id  : IN  プロセスID
    p_user_id     : IN  ユーザID
    p_program_id  : IN  プログラムID
    p_ccn         : IN  会社コード
    p_res_code    : OUT 処理結果コード（0: 正常終了、1: データなし、2: 異常終了）
*******************************************************************************/
PROCEDURE pr_add_l209d(
  p_message_id    IN  c_c221d.proc_id%TYPE,
  p_user_id       IN  c_l209d.insert_id%TYPE,
  p_program_id    IN  c_l209d.insert_program%TYPE,
  p_ccn           IN  c_l209d.ccn%TYPE,
  p_res_code      OUT VARCHAR2)
IS

  -- 自律型トランザクションを定義
  PRAGMA AUTONOMOUS_TRANSACTION;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  g_active_proc := 'pr_add_l209d';

  -- デフォールトの処理結果コードとして異常終了を設定
  p_res_code := c_res_code_error;

  -- [発注依頼データ変換_投資予算IF]から[発注振分情報]を生成
  INSERT
    INTO c_l209d(
         ccn,                     -- 会社コード
         po_num,                  -- 伝票番号
         po_line,                 -- 明細番号
         assets_no,               -- 固定資産番号
         revision,                -- 版数
         divided_amt,             -- 振分金額
         divided_date,            -- 振分実績日
         remarks,                 -- 備考
         lock_date,               -- タイムスタンプ日付
         lock_time,               -- タイムスタンプ時刻
         insert_dtm,              -- データ登録日時
         insert_program,          -- データ登録プログラム
         insert_id,               -- データ登録ID
         update_dtm,              -- データ更新日時
         update_program,          -- データ更新プログラム
         update_id)               -- データ更新ID
  SELECT p_ccn AS ccn,
         c.order_no AS po_num,
         '0001' AS po_line,
         c.assets_no,
         c.assets_revision AS revision,
         c.ord_amt AS divided_amt,
         TRUNC(SYSDATE) AS divided_date,
         '発注依頼時に仮作成' AS remarks,
         TRUNC(SYSDATE) AS lock_date,
         TO_CHAR(SYSDATE, 'HH24MISS') AS lock_time,
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') AS insert_dtm,
         p_program_id AS insert_program,
         p_user_id AS insert_id,
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') AS update_dtm,
         p_program_id AS update_program,
         p_user_id AS update_id
    FROM c_c221d c
-- 発注振分情報の作成不要になったので、作成しないように修正
--   WHERE c.proc_id = p_message_id
   WHERE 1<>1
     AND c.proc_id = p_message_id
     AND c.res_code = c_msg_cd_normal_end
     AND NOT EXISTS (
           SELECT *
             FROM c_l209d d
            WHERE d.ccn = c.ccn
              AND d.po_num = c.order_no
              AND d.po_line = '0001'
              AND d.assets_no = c.assets_no
              AND d.revision = c.assets_revision );

--  IF SQL%ROWCOUNT >= 1 THEN
    p_res_code := c_res_code_ok;
--  END IF;

  COMMIT;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 2016-04-27 fw)ishiguro add-start v2.002
    -- ■SQL例外の内容をデバグログに出力
    pr_debglog(p_ccn, SQLERRM);
    -- 2016-04-27 fw)ishiguro add-end

    ROLLBACK;

    -- 異常終了を設定
    p_res_code  := c_res_code_error;

    RETURN;

END pr_add_l209d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 発注依頼データI/F納入日設定
  概要   : 指定されたオーダNo.に対する[発注依頼データ変換IF]納入日を設定する。
           ■購買オーダ受入成功時に呼び出される。手書伝票の場合のみ
  名前   : pr_set_delv_date
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_order_no   : IN  注文No.（購買オーダ番号）
    p_delv_date  : IN  納入日
    p_user_id    : IN  ユーザID
    p_program_id : IN  プログラムID
    p_res_code   : OUT 処理結果コード（0: 正常終了、2: 異常終了）
*******************************************************************************/
PROCEDURE pr_set_delv_date(
  p_ccn         IN  c_c218d.ccn%TYPE,
  p_order_no    IN  c_c218d.order_no%TYPE,
  p_delv_date   IN  c_c218d.delv_date%TYPE,
  p_user_id     IN  c_c218d.update_id%TYPE,
  p_program_id  IN  c_c218d.update_program%TYPE,
  p_res_code    OUT VARCHAR2)
IS

BEGIN

  -- 実行中プロシジャ名を退避、設定
  g_active_proc := 'pr_set_delv_date';

  -- デフォールトの処理結果コードとして異常終了を設定
  p_res_code := c_res_code_error;

  -- [発注依頼データ変換IF]納入日を設定
  UPDATE c_c218d c
     SET delv_date      = p_delv_date,
         lock_date      = TRUNC(SYSDATE),
         lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program = p_program_id,
         update_id      = p_user_id
   WHERE c.ccn      = p_ccn
     AND c.order_no = p_order_no;

  IF SQL%ROWCOUNT = 1 THEN
  -- 更新件数が１件の場合

    -- 処理結果コードとして正常終了を設定
    p_res_code := c_res_code_ok;

  END IF;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 2016-04-27 fw)ishiguro add-start v2.002
    -- ■SQL例外の内容をデバグログに出力
    pr_debglog(p_ccn, SQLERRM);
    -- 2016-04-27 fw)ishiguro add-end

    RETURN;

END pr_set_delv_date;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 発注依頼データ変換_投資予算IF納入日設定
  概要   : 指定されたオーダNo.に対する[発注依頼データ変換_投資予算IF]納入日を
           設定する。
           ■購買オーダ受入成功時に呼び出される。投資予算の場合のみ
  名前   : pr_set_delv_date_of_c221d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_order_no   : IN  注文No.         （購買オーダ番号）
    p_delv_date  : IN  納入日          （2017/08/24より使用していません）
    p_user_id    : IN  ユーザID
    p_program_id : IN  プログラムID
    p_res_code   : OUT 処理結果コード  （0: 正常終了、2: 異常終了）
*******************************************************************************/
PROCEDURE pr_set_delv_date_of_c221d(
  p_ccn         IN  c_c221d.ccn%TYPE,
  p_order_no    IN  c_c221d.order_no%TYPE,
  p_delv_date   IN  c_c221d.delv_date_cmp%TYPE,
  p_user_id     IN  c_c221d.update_id%TYPE,
  p_program_id  IN  c_c221d.update_program%TYPE,
  p_res_code    OUT VARCHAR2)
IS

BEGIN

  -- 実行中プロシジャ名を退避、設定
  g_active_proc := 'pr_set_delv_date_of_c221d';

  -- デフォールトの処理結果コードとして異常終了を設定
  p_res_code := c_res_code_error;

/* 2017.08.24変更 TATAMI@CR
  -- [発注依頼データ変換_投資予算IF] 納入日を設定
  UPDATE c_c221d c
     SET delv_date_cmp  = p_delv_date,
         lock_date      = TRUNC(SYSDATE),
         lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program = p_program_id,
         update_id      = p_user_id
   WHERE c.ccn      = p_ccn
     AND c.order_no = p_order_no;
*/

  -- [発注依頼データ変換_投資予算IF] 納入日を設定
  UPDATE  C_C221D c
  SET     (
              DELV_DATE_CMP    -- 納入日
            , LOCK_DATE        -- ロック日付
            , LOCK_TIME        -- ロック時刻
            , UPDATE_DTM       -- 更新日
            , UPDATE_PROGRAM   -- 更新PGM
            , UPDATE_ID        -- 更新者
          ) = (
            SELECT  C_L208D.CHECKED_DATE                             -- 納入日       <-  部門確認日
                  , TRUNC(SYSDATE)                                   -- ロック日付
                  , TO_CHAR(SYSDATE, 'HH24MISS')                     -- ロック時刻
                  , TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS')        -- 更新日
                  , p_program_id                                     -- 更新PGM
                  , p_user_id                                        -- 更新者
            FROM    C_C221D                                          -- 発注依頼データ変換_投資予算IF
            INNER JOIN  C_L208D                                      -- 検収実績IF
              ON        C_L208D.CCN          = C_C221D.CCN           -- 会社コード
                    AND C_L208D.ORDER_NO     = C_C221D.ORDER_NO      -- オーダー番号
                    AND C_L208D.ORDER_RQT_ID = C_C221D.ORDER_RQT_ID  -- 発注依頼ID
                    AND C_L208D.BRANCH_NO    = C_C221D.BRANCH_NO     -- 枝番
                    AND C_L208D.CHECK_CODE   = '1'                   -- 検収区分 (1:完納 / 0:分納)
            WHERE  C_L208D.CCN               = p_ccn
               AND C_C221D.ORDER_NO          = p_order_no
          )
  WHERE   c.CCN          = p_ccn
      AND c.ORDER_NO     = p_order_no;


  IF SQL%ROWCOUNT = 1 THEN
  -- 更新件数が１件の場合

    -- 処理結果コードとして正常終了を設定
    p_res_code := c_res_code_ok;

  END IF;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 2016-04-27 fw)ishiguro add-start v2.002
    -- ■SQL例外の内容をデバグログに出力
    pr_debglog(p_ccn, SQLERRM);
    -- 2016-04-27 fw)ishiguro add-end

    RETURN;

END pr_set_delv_date_of_c221d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 検収実績IF処理結果、処理ID, 処理日設定
  概要   : 指定されたオーダNo.に対する[検収実績IF]に処理結果、処理ID, 処理日を
           設定する。
           ■購買オーダ受入時に、成功/失敗にかかわらず呼び出される。投資予算の
             場合のみ
  名前   : pr_set_res_code_of_l208d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_order_no     : IN  注文No.（購買オーダ番号）
    p_in_res_code  : IN  処理結果コード
    p_proc_id      : IN  処理ID
    p_user_id      : IN  ユーザID
    p_program_id   : IN  プログラムID
    p_out_res_code : OUT 処理結果コード（0: 正常終了、2: 異常終了）
*******************************************************************************/
PROCEDURE pr_set_res_code_of_l208d(
  p_ccn           IN  c_l208d.ccn%TYPE,
  p_order_no      IN  c_l208d.order_no%TYPE,
  p_in_res_code   IN  c_l208d.res_code%TYPE,
  p_proc_id       IN  c_l208d.proc_id%TYPE,
  p_user_id       IN  c_l208d.update_id%TYPE,
  p_program_id    IN  c_l208d.update_program%TYPE,
  p_out_res_code  OUT VARCHAR2)
IS

BEGIN

  -- 実行中プロシジャ名を退避、設定
  g_active_proc := 'pr_set_res_code_of_l208d';

  -- デフォールトの処理結果コードとして異常終了を設定
  p_out_res_code := c_res_code_error;

  -- [検収実績IF]処理結果、処理ID, 処理日を設定
  UPDATE c_l208d l
     SET res_code       = p_in_res_code,
         proc_id        = p_proc_id,
         proc_date      = SYSDATE,
         lock_date      = TRUNC(SYSDATE),
         lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program = p_program_id,
         update_id      = p_user_id
   WHERE l.ccn      = p_ccn
     AND l.order_no = p_order_no;

  IF SQL%ROWCOUNT = 1 THEN
  -- 更新件数が１件の場合

    -- 処理結果コードとして正常終了を設定
    p_out_res_code := c_res_code_ok;

  END IF;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 2016-04-27 fw)ishiguro add-start v2.002
    -- ■SQL例外の内容をデバグログに出力
    pr_debglog(p_ccn, SQLERRM);
    -- 2016-04-27 fw)ishiguro add-end

    RETURN;

END pr_set_res_code_of_l208d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 発注依頼データ変換_投資予算IFプロジェクトコード取得（PRO-IV用）
  概要   : 指定されたオーダNo.に対する[発注依頼データ変換_投資予算IF]プロジェクト
           コード（経理用6桁）を取得し、[汎用マスタ]を使用して<F11>peve-MaCS用
           5桁に変換し、グローバル変数に保持する。
           ■購買オーダ受入時に呼び出される。投資予算の場合のみ
  名前   : pr_get_prj_code
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn      : IN  会社コード
    p_order_no : IN  注文No.（購買オーダ番号）
*******************************************************************************/
PROCEDURE pr_get_prj_code(
  p_ccn       IN  c_c221d.ccn%TYPE,
  p_order_no  IN  c_c221d.order_no%TYPE)
IS

BEGIN

  -- 実行中プロシジャ名を退避、設定
  g_active_proc := 'pr_get_prj_code';

  g_prj_code := c_glovia_null_string;

  -- [発注依頼データ変換_投資予算IF]プロジェクトコード取得
  SELECT NVL((
           SELECT SUBSTR(x.code_key2, 1, 5)
             FROM c_x107d x
            WHERE x.ccn       = p_ccn
              AND x.mas_loc   = c_mas_loc_all
              AND x.code_key1 = c_code_key1_peve_project
              AND x.characters_short1 = c.prj_code
              AND ROWNUM      = 1),      -- □おまじない
           SUBSTR(c.prj_code, 1, 5))
    INTO g_prj_code
    FROM c_c221d c
   WHERE c.ccn      = p_ccn
     AND c.order_no = p_order_no
     AND ROWNUM     = 1;                -- □おまじない

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 2016-04-27 fw)ishiguro add-start v2.002
    -- ■SQL例外の内容をデバグログに出力
    pr_debglog(p_ccn, SQLERRM);
    -- 2016-04-27 fw)ishiguro add-end

    RETURN;

END pr_get_prj_code;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 発注依頼データ変換_投資予算IFプロジェクトコード取得（PRO-IV用）
  概要   : fn_get_prj_codeで取得したプロジェクトコードを返す。
           ■購買オーダ受入時に呼び出される。投資予算の場合のみ
  名前   : fn_get_prj_code
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
--------------------------------------------------------------------------------
  返値
    VARCHAR2 : プロジェクトコード
*******************************************************************************/
FUNCTION fn_get_prj_code RETURN VARCHAR2 IS

BEGIN

  -- 実行中プロシジャ名を退避、設定
  g_active_proc := 'fn_get_prj_code';

  RETURN g_prj_code;

END fn_get_prj_code;

-- 2016-04-27 fw)ishiguro add-start v2.002
/*******************************************************************************
  タイプ : プロシジャ
  機能   : デバグログに出力
  概要   : 指定されたデバグログメッセージの内容をデバグログに出力する。
           ■デバグログは、[C_X107D]('PEVE','ALL','LOG_DIR','01')の
             CHARACTERS_LONG1から取得したディレクトリ下のPEVEディレクトリ下に
             出力する。通常、/arch1/appl/logs/glovia/macsp1/PEVEとなる。
  名前   : pr_debglog
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn    : IN  会社コード
    p_logmsg : IN  ログメッセージ（通常はSQLERRM）
*******************************************************************************/
PROCEDURE pr_debglog(
  p_ccn     IN  VARCHAR2,
  p_logmsg  IN  VARCHAR2)
IS

BEGIN

  IF g_dbglog_filename IS NULL THEN
    g_dbglog_filename :=
        TO_CHAR(SYSDATE, 'YYYYMMDDHH24MISS') || '_' || c_program_name || '_00000.log';
  END IF;
  IF g_active_info IS NULL THEN
    C_DBGLOG(p_ccn, g_dbglog_filename, g_active_proc);
  ELSE
    C_DBGLOG(p_ccn, g_dbglog_filename, g_active_proc || ': ' || g_active_info);
  END IF;
  C_DBGLOG(p_ccn, g_dbglog_filename, p_logmsg);

  RETURN;

END pr_debglog;
-- 2016-04-27 fw)ishiguro add-end

END C_C5602Q;
/
