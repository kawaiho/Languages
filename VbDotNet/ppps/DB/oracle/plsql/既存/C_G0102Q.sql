CREATE OR REPLACE PACKAGE C_G0102Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 原材料在庫一覧表データ作成
  概要   : 原材料在庫一覧表データ作成を作成する。
  名前   : C_G0102Q
  履歴   :
    2011/04/04  FJCL)T.ITOU  新規作成  V1.001
    2017/10/06  FJ)H.AGATA   修正      V1.002 C_G203Dキー重複対応
*******************************************************************************/																		

  -- プロシージャ、関数宣言
  PROCEDURE pr_create_material_inventory(
    pi_process_id	IN	VARCHAR2,		-- プロセスID
    pi_user_id		IN	VARCHAR2,		-- ユーザID
    pi_program_id	IN	VARCHAR2,		-- プログラムID
    pi_ccn		IN	VARCHAR2,		-- 会社コード
    pi_target_yymm	IN	NUMBER,			-- 対象年月
    pi_fixed_div	IN	VARCHAR2,		-- 確定区分
    po_ret_code		OUT	NUMBER,			-- 処理結果コード
    po_ret_dtl_code	OUT	VARCHAR2		-- 処理結果詳細コード
  );	

  -- 処理結果コード
  c_ret_code_ok		CONSTANT NUMBER(1)  := 0;	-- 戻り値_正常終了：0
  c_ret_code_commit	CONSTANT NUMBER(1)  := 1;	-- 戻り値_本締めデータ作成済み：1
  c_ret_code_error	CONSTANT NUMBER(1)  := 2;	-- 戻り値_異常終了：2
  c_ret_code_normal	CONSTANT VARCHAR2(1):= NULL;	-- 正常値
  c_msg_cd_nodata	CONSTANT VARCHAR2(5):= 'W0306';	-- 検索条件に該当するデータはありません。条件を変更してください。

END C_G0102Q;
/


CREATE OR REPLACE PACKAGE BODY C_G0102Q
IS
/*******************************************************************************
  タイプ : パッケージ本体
  機能   : 原材料在庫一覧表データ作成
  概要   : 原材料在庫一覧表データ作成を作成する。
  名前   : C_G0102Q
  履歴   :
    2011/04/04  FJCL)T.ITOU  新規作成
*******************************************************************************/																		


PROCEDURE pr_create_material_inventory(
  pi_process_id		IN	VARCHAR2,	-- プロセスID
  pi_user_id		IN	VARCHAR2,	-- ユーザID
  pi_program_id		IN	VARCHAR2,	-- プログラムID
  pi_ccn		IN	VARCHAR2,	-- 会社コード
  pi_target_yymm	IN	NUMBER,		-- 対象年月
  pi_fixed_div		IN	VARCHAR2,	-- 確定区分
  po_ret_code		OUT	NUMBER,		-- 処理結果コード
  po_ret_dtl_code	OUT	VARCHAR2	-- 処理結果詳細コード
)
IS
/*******************************************************************************
  タイプ : プロシジャ
  機能   : 原材料在庫一覧表データ作成
  概要   : 原材料在庫一覧表データ作成を作成する。
  名前   : pr_create_material_inventory
--------------------------------------------------------------------------------
  パラメタ一覧
   p_process_id      : IN  プロセスID
   p_user_id         : IN  ユーザID
   p_program_id      : IN  プログラムID
   p_ccn             : IN  会社コード
   p_target_yymm     : IN  対象年月
   p_fixed_div       : IN  確定区分
   p_ret_code        : OUT 処理結果コード
   p_ret_dtl_code    : OUT 処理結果詳細コード
*******************************************************************************/
--★★★総括は受入のみ、明細は振替、移動も

  -- 変数
  nm_row_count		NUMBER		:= 0;				-- レコードカウント
  vc_m_first		VARCHAR2(8)	:= pi_target_yymm * 100 + 1;	-- 対象年月の朔日
  nm_buy_qty_acc	NUMBER(15,4)	:= 0;				-- 購入実績加算領域
  nm_buy_pi_count	NUMBER(15,4)	:= 0;				-- 当月末在庫退避領域
  nm_recv_count		NUMBER(15,4)	:= 0;				-- 購入明細セット値領域
  nm_Detail_count	NUMBER(15,4)	:= 0;
  vc_exit_flg		VARCHAR2(1)	:= '0';				-- 購入明細作成スキップフラグ
  nm_202_buy_pi_count	NUMBER(15,4)	:= 0;				-- 原材料在庫テーブルの在庫数
  nm_202_buy_std_cost	NUMBER(15,4)	:= 0;				-- 原材料在庫テーブルの標準単価
  nm_202_adj_std_cost	NUMBER(15,4)	:= 0;				-- 原材料在庫テーブルの調整後標準単価
  vc_Total_FLG		VARCHAR2(1)	:= '0';
  nm_pre_target_yymm	NUMBER(6);					-- 対象年月 - 1か月(先月)
  nm_save_span		NUMBER(2);					-- データ保存年数
  nm_del_target_yymm	NUMBER(6);					-- 削除対象年月

  vc_ccn		C_C205D.CCN%TYPE;
  vc_item		C_C205D.ITEM%TYPE;
  vc_revision		C_C205D.REVISION%TYPE;

  -- 定数
  cn_kbn_tmp		VARCHAR2(1)	:= '1';				-- 仮締め：'1'
  cn_kbn_cmt		VARCHAR2(1)	:= '2';				-- 本締め：'2'
  cn_kbn_buy		VARCHAR2(1)	:= 'B';				-- 調整後購入単価
  cn_kbn_std		VARCHAR2(1)	:= 'C';				-- 調整後標準単価
  cn_err_yymm		NUMBER(6)	:= 999999;			-- 購入明細エラー時の年月
  cn_cd_rn_H1		VARCHAR2(4)	:= 'A101';			-- 理由_手書き直材：A101
  cn_cd_rn_H2		VARCHAR2(4)	:= 'A302';			-- 理由_手書き間材：A302
  cn_cd_rn_H3		VARCHAR2(4)	:= 'A303';			-- 理由_手書き金型：A303
  cn_cd_rn_H4		VARCHAR2(4)	:= 'A304';			-- 理由_手書き固定資産：A304
  cn_cd_rn_H5		VARCHAR2(4)	:= 'A305';			-- 理由_手書き研究：A305
  cn_cd_rn_H6		VARCHAR2(4)	:= 'A306';			-- 理由_手書き修繕：A306
  cn_cd_rn_H7		VARCHAR2(4)	:= 'A307';			-- 理由_手書きその他：A307
  cn_cd_rn_RB		VARCHAR2(4)	:= 'A208';			-- 理由_返品：A208
  cn_cd_rn_PO		VARCHAR2(4)	:= 'C101';			-- 理由_PO受入(直/間)：C101
  cn_cd_rn_F1		VARCHAR2(4)	:= 'F001';			-- 理由_値差(増)：F001
  cn_cd_rn_F2		VARCHAR2(4)	:= 'F002';			-- 理由_値差(減)：F002
  cn_cd_rn_SC		VARCHAR2(4)	:= 'A110';			-- 理由_仕入先支給取消：A110
  cn_cd_rn_FT		VARCHAR2(4)	:= 'B401';			-- 理由_振替移動：B401
  cn_cd_rn_FC		VARCHAR2(4)	:= 'B103';			-- 理由_振替取消：B103
  cn_cd_rn_OT		VARCHAR2(4)	:= 'D401';			-- 理由_出庫移動：D401


  -- 総受入数取得カーソル
  CURSOR cur_GetRecvTotal IS
    SELECT	ccn,
    		item,
    		revision,
    		SUM(buy_qty)	buy_qty_total
    FROM
    		(
    		 SELECT	ccn,
    			item,
    			revision,
    			DECODE(reason,  cn_cd_rn_RB, -1 * buy_qty,
    					cn_cd_rn_F2, -1 * buy_qty,
    							  buy_qty) buy_qty		-- 返品、値差減は(-)
    		 FROM	c_c205d								-- 受入履歴
    		 -- 手書き(直材)、PO受入(直/間)						-- rec_dateはINDEXに当てるため
    		 -- 手書き(直材以外)
    		 -- 値差(増)
    		 -- 返品
    		 -- 値差(減)
    		 WHERE	TO_NUMBER(TO_CHAR(rec_date, 'YYYYMM')) <= pi_target_yymm	-- 対象年月以前の受入が対象
    		 AND	reason	IN (cn_cd_rn_H1, cn_cd_rn_PO,				-- 手書き(直材)、PO受入
    				    cn_cd_rn_H2, cn_cd_rn_H3, cn_cd_rn_H4, cn_cd_rn_H5, cn_cd_rn_H6, cn_cd_rn_H7,
    											-- 手書き(直材以外)
    				    cn_cd_rn_F1,					-- 値差(増)
    				    cn_cd_rn_RB, cn_cd_rn_F2				-- 返品、値差(減)
    				    )
    		 AND	ccn		= vc_ccn
    		 AND	item		= vc_item
    		 AND	revision	= vc_revision
    		)	rr
    GROUP BY
    		ccn,
    		item,
    		revision
    ;

  -- 原材料在庫一覧カーソル
  CURSOR cur_Get202 IS
    SELECT	ccn,						-- 会社コード
    		item,						-- 品目
    		revision,					-- 版数
    		buy_pi_count,					-- 在庫数
    		buy_std_cost,					-- 標準単価
    		NVL(adj_buy_std_cost, buy_std_cost) adj_std_cost-- 調整後標準単価
    FROM	c_g202d
    WHERE	fixed_div	= pi_fixed_div
    AND		fixed_yymm	= pi_target_yymm
    ORDER BY	ccn,
    		item,
    		revision
    ;

  -- 原材料在庫購入明細カーソル
  CURSOR cur_GetBuyDetail IS
    SELECT	hd.ccn,						-- 会社コード
    		hd.item,					-- 品目
    		hd.revision,					-- 版数
    		hd.fixed_div,					-- 確定区分
    		hd.fixed_yymm,					-- 確定年月
    		dt.rec_date_ym,					-- 受入日(年月変換のMAX)
    		dt.rec_date,					-- 受入日(MAX)
    		dt.sort_date,					-- 購入明細ソート用日付
    		dt.sort_time,					-- 購入明細ソート用時間
    		dt.buy_unit_price,				-- 購入単価
    		dt.adj_buy_price,				-- 調整後購入単価
    		dt.buy_qty_total,				-- 過去すべての購入実績
    		hd.buy_pi_count,				-- 当月末在庫
    		NVL(hd.adj_buy_std_cost, hd.buy_std_cost)	-- 購買単位標準単価or購買単位調整後標準単価
    FROM	c_g202d		hd,				-- 原材料在庫一覧テーブル
    		(
    		 -- 購入実績の集計(受入年月、購入単価、調整後購入単価別)
    		 SELECT	rr.ccn,	
    			rr.item,
    			rr.revision,
				/* 2017-10-06 FJ)H.AGATA del_start*/
    			-- rr.vendor,				-- 仕入先
    			-- rr.pur_loc,				-- 購買ロケーション
				/* 2017-10-06 FJ)H.AGATA del_end*/
    			pi_fixed_div,
    			pi_target_yymm,
    			TO_NUMBER(MAX(TO_CHAR(rr.rec_date, 'YYYYMM')))	rec_date_ym,
    			TO_CHAR(MAX(rr.rec_date), 'YYYYMMDD')		rec_date,
    			MAX(rr.sort_date)				sort_date,
    			MAX(rr.sort_time)				sort_time,
    			SUM(rr.buy_qty)					buy_qty_total,
    			rr.buy_unit_price,
    			NVL(ap.adj_buy_price, rr.buy_unit_price) adj_buy_price
    		 FROM	(
    			 SELECT	ccn,
    				item,
    				revision,
    				vendor,
    				pur_loc,
    				pi_fixed_div,
    				pi_target_yymm,
    				rec_date,
    				DECODE(REASON,cn_cd_rn_F1,TO_NUMBER(TO_CHAR(rec_date, 'YYYYMMDD')) * 10 + 2,
    					      cn_cd_rn_F2,TO_NUMBER(TO_CHAR(rec_date, 'YYYYMMDD')) * 10 + 1,
    							  TO_NUMBER(TO_CHAR(rec_date, 'YYYYMMDD'))) sort_date,
    				TO_NUMBER(TO_CHAR(lock_date, 'YYYYMMDD')  ||
    					  TO_CHAR(TO_DATE(SUBSTR('000000' || lock_time, -6), 'HH24MISS'), 'HH24MISS'))
    												sort_time,
    				DECODE(reason,  cn_cd_rn_RB, -1 * buy_qty,
    						cn_cd_rn_F2, -1 * buy_qty,
    								  buy_qty) buy_qty,		-- 返品、値差減は(-)
    				buy_unit_price
    			 FROM	c_c205d
    			 -- 手書き(直材)、PO受入(直/間)						-- rec_dateはINDEXに当てるため
    			 -- 手書き(直材以外)
    			 -- 値差(増)
    			 -- 返品
    			 -- 値差(減)
    			 WHERE	TO_NUMBER(TO_CHAR(rec_date, 'YYYYMM')) <= pi_target_yymm	-- 対象年月以前の受入が対象
    		 	 AND	reason	IN (cn_cd_rn_H1, cn_cd_rn_PO,				-- 手書き(直材)、PO受入
    					    cn_cd_rn_H2, cn_cd_rn_H3, cn_cd_rn_H4, cn_cd_rn_H5, cn_cd_rn_H6, cn_cd_rn_H7,
    												-- 手書き(直材以外)
    					    cn_cd_rn_F1,					-- 値差(増)
    					    cn_cd_rn_RB, cn_cd_rn_F2				-- 返品、値差(減)
    					    )
    			)	rr,
    			(
    			 -- 調整後購入単価を有効開始日から取得
    			 -- (有効開始日<= 受入日であるMAX有効開始日の調整後購入単価)
    			 SELECT	rr.ccn,
    				rr.item,
    				rr.revision,
    				rr.vendor,
    				rr.pur_loc,
    				rr.rec_date,
    				MAX(ap.effbeg_date)	effbeg_date, 
    				MAX(ap.adj_buy_price)	adj_buy_price 
    			 FROM	c_a112d		ap,		-- 調整後単価
    				(				-- 受入履歴
    				 SELECT	ccn,
    					item,
    					revision,
    					vendor,
    					pur_loc,
    					rec_date
    				 FROM	c_c205d
    				 -- 手書き(直材)、PO受入(直/間)						-- rec_dateはINDEXに当てるため
    				 -- 手書き(直材以外)
    				 -- 値差(増)
    				 -- 返品
    				 -- 値差(減)
    				 WHERE	TO_NUMBER(TO_CHAR(rec_date, 'YYYYMM')) <= pi_target_yymm	-- 対象年月以前の受入が対象
    				 AND	reason	IN (cn_cd_rn_H1, cn_cd_rn_PO,				-- 手書き(直材)、PO受入
    						    cn_cd_rn_H2, cn_cd_rn_H3, cn_cd_rn_H4, cn_cd_rn_H5, cn_cd_rn_H6, cn_cd_rn_H7,
    													-- 手書き(直材以外)
    						    cn_cd_rn_F1,					-- 値差(増)
    						    cn_cd_rn_RB, cn_cd_rn_F2				-- 返品、値差(減)
    						    )
    				)		rr
    			 WHERE	ap.buy_div	= cn_kbn_buy					-- 調整後購買単価
    			 AND	rr.ccn		= ap.ccn
    			 AND	rr.item		= ap.item
    			 AND	rr.revision	= ap.revision
    			 AND	rr.vendor	= ap.vendor
    			 AND	ap.effbeg_date	<= rr.rec_date
    			 GROUP BY
    				rr.ccn,
    				rr.item,
    				rr.revision,
    				rr.vendor,
    				rr.pur_loc,
    				rr.rec_date
    			)	ap
    		WHERE	rr.ccn		= ap.ccn(+)
    		AND	rr.item		= ap.item(+)
    		AND	rr.revision	= ap.revision(+)
    		AND	rr.vendor	= ap.vendor(+)
    		AND	rr.pur_loc	= ap.pur_loc(+)
    		AND	rr.rec_date	= ap.rec_date(+)
    		GROUP BY
    			rr.ccn,
    			rr.item,
    			rr.revision,
				/* 2017-10-06 FJ)H.AGATA del_start*/
    			--rr.vendor,
    			--rr.pur_loc,
				/* 2017-10-06 FJ)H.AGATA del_start*/
    			pi_fixed_div,
    			pi_target_yymm,
    			rr.buy_unit_price,
    			NVL(ap.adj_buy_price, rr.buy_unit_price)
    		)	dt
    WHERE	hd.ccn		= dt.ccn
    AND		hd.item		= dt.item
    AND		hd.revision	= dt.revision
    AND		hd.fixed_div	= pi_fixed_div
    AND		hd.fixed_yymm	= pi_target_yymm
    AND		hd.ccn		= vc_ccn
    AND		hd.item		= vc_item
    AND		hd.revision	= vc_revision
    ORDER BY	hd.item,
    		dt.rec_date_ym		DESC,
    		dt.rec_date		DESC,
    		dt.sort_date		DESC,
    		dt.sort_time		DESC
    ;

  -- 原材料在庫購入明細 行数カーソル
  CURSOR cur_GetBuyDetail_CNT IS
    SELECT	COUNT(*) cnt
    FROM	(
    		 SELECT	hd.ccn,						-- 会社コード
    			hd.item,					-- 品目
    			hd.revision,					-- 版数
    			hd.fixed_div,					-- 確定区分
    			hd.fixed_yymm,					-- 確定年月
    			dt.rec_date_ym,					-- 受入日(年月変換)
    			dt.buy_unit_price,				-- 購入単価
    			dt.adj_buy_price,				-- 調整後購入単価
    			dt.buy_qty_total,				-- 過去すべての購入実績
    			hd.buy_pi_count,				-- 当月末在庫
    			NVL(hd.adj_buy_std_cost, hd.buy_std_cost)	-- 購買単位標準単価or購買単位調整後標準単価
   		 FROM	c_g202d		hd,				-- 原材料在庫一覧テーブル
    			(
    			 -- 購入実績の集計(受入年月、購入単価、調整後購入単価別)
    			 SELECT	rr.ccn,	
    				rr.item,
    				rr.revision,
    				rr.vendor,				-- 仕入先
    				rr.pur_loc,				-- 購買ロケーション
    				pi_fixed_div,
    				pi_target_yymm,
    				TO_NUMBER(MAX(TO_CHAR(rr.rec_date, 'YYYYMM')))	rec_date_ym,
    				SUM(rr.buy_qty)					buy_qty_total,
    				rr.buy_unit_price,
    				NVL(ap.adj_buy_price, rr.buy_unit_price) adj_buy_price
    			 FROM	(
    				 SELECT	ccn,
    					item,
    					revision,
    					vendor,
    					pur_loc,
    					pi_fixed_div,
    					pi_target_yymm,
    					rec_date,
    					DECODE(reason,  cn_cd_rn_RB, -1 * buy_qty,
    							cn_cd_rn_F2, -1 * buy_qty,
    									  buy_qty) buy_qty,		-- 返品、値差減は(-)
    					buy_unit_price
    				 FROM	c_c205d
    				 -- 手書き(直材)、PO受入(直/間)						-- rec_dateはINDEXに当てるため
    				 -- 手書き(直材以外)
    				 -- 値差(増)
    				 -- 返品
    				 -- 値差(減)
    				 WHERE	TO_NUMBER(TO_CHAR(rec_date, 'YYYYMM')) <= pi_target_yymm	-- 対象年月以前の受入が対象
    		 		 AND	reason	IN (cn_cd_rn_H1, cn_cd_rn_PO,				-- 手書き(直材)、PO受入
    						    cn_cd_rn_H2, cn_cd_rn_H3, cn_cd_rn_H4, cn_cd_rn_H5, cn_cd_rn_H6, cn_cd_rn_H7,
    													-- 手書き(直材以外)
    						    cn_cd_rn_F1,					-- 値差(増)
    						    cn_cd_rn_RB, cn_cd_rn_F2				-- 返品、値差(減)
    						    )
    				)	rr,
    				(
    				 -- 調整後購入単価を有効開始日から取得
    				 -- (有効開始日<= 受入日であるMAX有効開始日の調整後購入単価)
    				 SELECT	rr.ccn,
    					rr.item,
    					rr.revision,
    					rr.vendor,
    					rr.pur_loc,
    					rr.rec_date,
    					MAX(ap.effbeg_date)	effbeg_date, 
    					MAX(ap.adj_buy_price)	adj_buy_price 
    				 FROM	c_a112d		ap,		-- 調整後単価
    					(				-- 受入履歴
    					 SELECT	ccn,
    						item,
    						revision,
    						vendor,
    						pur_loc,
    						rec_date
    					 FROM	c_c205d
    					 -- 手書き(直材)、PO受入(直/間)						-- rec_dateはINDEXに当てるため
    					 -- 手書き(直材以外)
    					 -- 値差(増)
    					 -- 返品
    					 -- 値差(減)
    					 WHERE	TO_NUMBER(TO_CHAR(rec_date, 'YYYYMM')) <= pi_target_yymm	-- 対象年月以前の受入が対象
    					 AND	reason	IN (cn_cd_rn_H1, cn_cd_rn_PO,				-- 手書き(直材)、PO受入
    							    cn_cd_rn_H2, cn_cd_rn_H3, cn_cd_rn_H4, cn_cd_rn_H5, cn_cd_rn_H6, cn_cd_rn_H7,
    														-- 手書き(直材以外)
    							    cn_cd_rn_F1,					-- 値差(増)
    							    cn_cd_rn_RB, cn_cd_rn_F2				-- 返品、値差(減)
    							    )
    					)		rr
    				 WHERE	ap.buy_div	= cn_kbn_buy					-- 調整後購買単価
    				 AND	rr.ccn		= ap.ccn
    				 AND	rr.item		= ap.item
    				 AND	rr.revision	= ap.revision
    				 AND	rr.vendor	= ap.vendor
    				 AND	ap.effbeg_date	<= rr.rec_date
    				 GROUP BY
    					rr.ccn,
    					rr.item,
    					rr.revision,
    					rr.vendor,
    					rr.pur_loc,
    					rr.rec_date
    				)	ap
    			WHERE	rr.ccn		= ap.ccn(+)
    			AND	rr.item		= ap.item(+)
    			AND	rr.revision	= ap.revision(+)
    			AND	rr.vendor	= ap.vendor(+)
    			AND	rr.pur_loc	= ap.pur_loc(+)
    			AND	rr.rec_date	= ap.rec_date(+)
    			GROUP BY
    				rr.ccn,
    				rr.item,
    				rr.revision,
    				rr.vendor,
    				rr.pur_loc,
    				pi_fixed_div,
    				pi_target_yymm,
    				rr.buy_unit_price,
    				NVL(ap.adj_buy_price, rr.buy_unit_price)
    			)	dt
    		WHERE	hd.ccn		= dt.ccn
    		AND	hd.item		= dt.item
    		AND	hd.revision	= dt.revision
    		AND	hd.fixed_div	= pi_fixed_div
    		AND	hd.fixed_yymm	= pi_target_yymm
    		AND	hd.ccn		= vc_ccn
    		AND	hd.item		= vc_item
    		AND	hd.revision	= vc_revision
    )
    ;


BEGIN

  po_ret_code		:= 0;		-- 処理結果コード
  po_ret_dtl_code	:= '0';		-- 処理結果詳細コード
  vc_ccn		:= NULL;
  vc_item		:= NULL;
  vc_revision		:= NULL;
  nm_pre_target_yymm	:= TO_NUMBER(
                             TO_CHAR(
                               ADD_MONTHS(
                                 TO_DATE(
                                   TO_CHAR(((pi_target_yymm * 100) + 1)), 'YYYYMMDD'), -1), 'YYYYMM'));

  -- 過去データ削除
  SELECT	numerical1
  INTO		nm_save_span
  FROM		c_x107d
  WHERE		code_key1	= 'SAVE_SPAN'
  AND		code_key2	= 'G0201S'
  ;

  -- 削除対象年月→7年前の前年以前
  nm_del_target_yymm	:= TRUNC(pi_target_yymm - (nm_save_span * 100), -1) + 1;

  -- 削除対象年月の各データ削除
  DELETE	c_g201d
  WHERE		fixed_yymm	< nm_del_target_yymm
  ;
  DELETE	c_g202d
  WHERE		fixed_yymm	< nm_del_target_yymm
  ;
  DELETE	c_g203d
  WHERE		fixed_yymm	< nm_del_target_yymm
  ;
  DELETE	c_g204d
  WHERE		fixed_yymm	< nm_del_target_yymm
  ;

  
  -- 本締めデータ作成済み確認
  SELECT	COUNT(*)
  INTO		nm_row_count
  FROM		c_g202d
  WHERE		fixed_div	= cn_kbn_cmt
  AND		fixed_yymm	= pi_target_yymm
  ;

  -- 本締めデータ作成済みの場合は処理終了
  IF nm_row_count <> 0 THEN

    -- 処理結果コード：正常終了を設定
    po_ret_code		:= c_ret_code_commit;			-- 戻り値_本締めデータ作成済み：1
    -- 処理結果詳細コード：エラーなしを設定
    po_ret_dtl_code	:= c_ret_code_normal;

    -- 処理終了
    RETURN;

  END IF;


  -- 仮締めデータ未作成確認
  SELECT	COUNT(*)
  INTO		nm_row_count
  FROM		c_g202d
  WHERE		fixed_div	= cn_kbn_tmp
  AND		fixed_yymm	= pi_target_yymm
  ;

  -- 本締め作成時に、仮締めデータ未作成の場合は処理終了
  IF pi_fixed_div = cn_kbn_cmt AND nm_row_count = 0 THEN

    -- 処理結果コード：正常終了を設定
    po_ret_code := c_ret_code_OK;
    -- 処理結果詳細コード：対象データ不在を設定
    po_ret_dtl_code := c_msg_cd_nodata;

    -- 処理終了
    RETURN;

  -- 本締め作成時に、仮締めデータ作成済みの場合は確定区分更新
  ELSIF pi_fixed_div = cn_kbn_cmt AND nm_row_count <> 0 THEN

    -- 本締め かつ 対象年月の原材料在庫一覧データ区分更新
    UPDATE	c_g202d
    SET		fixed_div	= cn_kbn_cmt,
    		lock_date	= TO_DATE(TO_CHAR(SYSDATE, 'YYYY/MM/DD')),	-- LOCK_DATE
    		lock_time	= TO_CHAR(SYSDATE, 'HH24MISS'),			-- LOCK_TIME
    		update_dtm	= TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),	-- データ更新日時(YYYY/MM/DD HH24:MI:SS)
    		update_program	= pi_program_id,				-- データ更新元プログラム
    		update_id	= pi_user_id					-- データ更新元リソース    WHERE	fixed_div	= cn_kbn_tmp
    WHERE	fixed_div	= cn_kbn_tmp
    AND		fixed_yymm	= pi_target_yymm
    ;

    -- 本締め かつ 対象年月の原材料在庫一覧購入明細データ区分更新
    UPDATE	c_g203d
    SET		fixed_div	= cn_kbn_cmt,
    		lock_date	= TO_DATE(TO_CHAR(SYSDATE, 'YYYY/MM/DD')),	-- LOCK_DATE
    		lock_time	= TO_CHAR(SYSDATE, 'HH24MISS'),			-- LOCK_TIME
    		update_dtm	= TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),	-- データ更新日時(YYYY/MM/DD HH24:MI:SS)
    		update_program	= pi_program_id,				-- データ更新元プログラム
    		update_id	= pi_user_id					-- データ更新元リソース    WHERE	fixed_div	= cn_kbn_tmp
    WHERE	fixed_div	= cn_kbn_tmp
    AND		fixed_yymm	= pi_target_yymm
    ;

    -- 本締め かつ 対象年月の原材料在庫一覧明細データ区分更新
    UPDATE	c_g204d
    SET		fixed_div	= cn_kbn_cmt,
    		lock_date	= TO_DATE(TO_CHAR(SYSDATE, 'YYYY/MM/DD')),	-- LOCK_DATE
    		lock_time	= TO_CHAR(SYSDATE, 'HH24MISS'),			-- LOCK_TIME
    		update_dtm	= TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),	-- データ更新日時(YYYY/MM/DD HH24:MI:SS)
    		update_program	= pi_program_id,				-- データ更新元プログラム
    		update_id	= pi_user_id					-- データ更新元リソース    WHERE	fixed_div	= cn_kbn_tmp
    WHERE	fixed_div	= cn_kbn_tmp
    AND		fixed_yymm	= pi_target_yymm
    ;

    COMMIT;

    -- 処理結果コード：正常終了を設定
    po_ret_code		:= c_ret_code_ok;
    -- 処理結果詳細コード：エラーなしを設定
    po_ret_dtl_code	:= c_ret_code_normal;

    -- 処理終了
    RETURN;

  END IF;


  -- 仮締めの場合は既存データ削除後に再作成
  IF pi_fixed_div = cn_kbn_tmp THEN

    -- 仮締め かつ 対象年月の原材料在庫一覧データ削除
    DELETE	c_g202d
    WHERE	fixed_div	= cn_kbn_tmp
    AND		fixed_yymm	= pi_target_yymm
    ;

    -- 仮締め かつ 対象年月の原材料在庫一覧購入明細データ削除
    DELETE	c_g203d
    WHERE	fixed_div	= cn_kbn_tmp
    AND		fixed_yymm	= pi_target_yymm
    ;

    -- 仮締め かつ 対象年月の原材料在庫一覧明細データ削除
    DELETE	c_g204d
    WHERE	fixed_div	= cn_kbn_tmp
    AND		fixed_yymm	= pi_target_yymm
    ;

  END IF;

  -- ☆2011/08/22 修正 今月棚卸数0ものの追加 START
  INSERT
  INTO		c_g201d
  SELECT	pi.ccn,						-- 会社コード
  		pi.mas_loc,					-- マスタロケーション
  		pi.budget_group,				-- 予算単位
  		pi.item,					-- 品目
  		pi.revision,					-- 版数
  		pi.location,					-- ロケーション
  		pi.bin,						-- 棚
  		pi.fixed_yymm,					-- 対象年月
  		pi.stock_um,					-- 在庫単位
  		pi.std_cost,					-- 標準原価
  		pi.buy_um,					-- 購買単位
  		pi.buy_um_scalar,				-- 購買単位変換係数
  		pi.buy_std_cost,				-- 購買単位標準原価
  		pi.p_buy_pi_count,				-- 前月末棚卸数の合計
  		0,						-- 凍結在庫の合計
  		0,						-- 調整後凍結在庫の合計
  		0,						-- 棚卸数の合計
		NULL,						-- USER_ALPHA1
		NULL,						-- USER_ALPHA2
		NULL,						-- USER_ALPHA3
		NULL,						-- USER_NUM1
		NULL,						-- USER_NUM2
		NULL,						-- USER_NUM3
		NULL,						-- USER_DATE
		NULL,						-- USER_TIME
		TRUNC(SYSDATE),					-- LOCK_DATE
		TO_CHAR(SYSDATE, 'HH24MISS'),			-- LOCK_TIME
		TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),	-- データ登録日時(YYYY/MM/DD HH24:MI:SS)
		pi_program_id,					-- データ登録元プログラム
		pi_user_id,					-- データ登録元リソース
		TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),	-- データ更新日時(YYYY/MM/DD HH24:MI:SS)
		pi_program_id,					-- データ更新元プログラム
		pi_user_id					-- データ更新元リソース
  FROM 		(						-- 今月末在庫
  		 SELECT	gz.ccn,						-- 会社コード
  			gz.mas_loc,					-- マスタロケーション
  			gz.budget_group,				-- 予算単位
  			gz.item,					-- 品目
  			gz.revision,					-- 版数
  			gz.location,					-- ロケーション
  			gz.bin,						-- 棚
  			pi_target_yymm		fixed_yymm,		-- 対象年月
  			gz.stock_um,					-- 在庫単位
  			gz.std_cost,					-- 標準原価
  			gz.buy_um,					-- 購買単位
  			gz.buy_um_scalar,				-- 購買単位変換係数
  			gz.buy_std_cost,				-- 購買単位標準原価
  			SUM(buy_pi_count)	p_buy_pi_count,		-- 前月末棚卸数の合計
  			SUM(gz.buy_frzn_oh_qty)	s_buy_frzn_oh_qty,	-- 凍結在庫の合計
  			SUM(gz.buy_adj_frz_qty)	s_buy_adj_frz_qty,	-- 調整後凍結在庫の合計
  			SUM(gz.buy_pi_count)	s_buy_pi_count		-- 棚卸数の合計
  		 FROM	c_g201d gz					-- 月次確定在庫
  		 WHERE	gz.fixed_yymm	= nm_pre_target_yymm		-- 対象年月
  		 GROUP BY
  			gz.ccn,
  			gz.mas_loc,
  			gz.budget_group,
  			gz.item,
  			gz.revision,
  			gz.location,
  			gz.bin,
  			gz.stock_um,
  			gz.std_cost,
  			gz.buy_um,
  			gz.buy_um_scalar,
  			gz.buy_std_cost
  		) pi
  WHERE NOT EXISTS	(SELECT	'X'
  			 FROM	c_g201d	pc
  			 WHERE	pc.ccn		= pi.ccn
  			 AND	pc.mas_loc	= pi.mas_loc
  			 AND	pc.budget_group	= pi.budget_group
  			 AND	pc.item		= pi.item
  			 AND	pc.revision	= pi.revision
  			 AND	pc.location	= pi.location
  			 AND	pc.bin		= pi.bin
  			 AND	pc.fixed_yymm	= pi_target_yymm
  			)
  ;
  -- ☆2011/08/22 修正 今月棚卸数0ものの追加 END

  -- ①原材料在庫一覧データ(ヘッダ)への追加
  INSERT
  INTO		c_g202d						-- ()内は帳票項目名
  SELECT	im.ccn,						-- 会社コード
    		im.item,					-- 品目(品番)
    		im.revision,					-- 版数
    		pi_fixed_div,					-- 確定区分
    		pi_target_yymm,					-- 確定年月
    		it.description,					-- 品名(品名)
    		im.buy_um,					-- 購買単位(単位)
    		NVL(sc.std_price,0),				-- 購買単位標準単価(標準単価)
    		NVL(ac.adj_std_cost, sc.std_price),		-- 調整後購買単位標準単価(調整後標準単価)
    		NVL(ms.prv_buy_pi_count, 0),			-- 前月末購買単位棚卸数(前月末在庫数:処理対象月から見て前々月)
    		NVL(rr.total_buy_qty, 0),			-- 購買単位入庫数(当月入庫数)
    		(NVL(ms.prv_buy_pi_count, 0) + NVL(rr.total_buy_qty, 0)) - 
    		    (NVL(ms.buy_pi_count, 0) - NVL(ms.buy_frzn_oh_qty, 0) + 
    		     NVL(ms.buy_pi_count, 0)),			-- 購買単位出庫数(当月出庫数)
    		NVL(ms.buy_adj_frz_qty, 0),			-- 購買単位調整凍結在庫数
    		NVL(ms.buy_frzn_oh_qty, 0),			-- 購買単位凍結在庫数
    		NVL(ms.buy_pi_count, 0),			-- 購買単位棚卸数(当月末在庫数:処理対象月から見て前月)
    		NVL(ms.buy_pi_count, 0) - NVL(ms.buy_adj_frz_qty, 0),
    								-- 購買単位調整数(翌月出庫見合い分)
    		NVL(ms.buy_pi_count, 0) * NVL(ac.adj_std_cost, sc.std_price),
    								-- 在庫金額_標準単価(在庫金額_標準単価)
    		NULL,						-- USER_ALPHA1
    		NULL,						-- USER_ALPHA2
    		NULL,						-- USER_ALPHA3
    		NULL,						-- USER_NUM1
    		NULL,						-- USER_NUM2
    		NULL,						-- USER_NUM3
    		NULL,						-- USER_DATE
    		NULL,						-- USER_TIME
    		TO_DATE(TO_CHAR(SYSDATE, 'YYYY/MM/DD')),	-- LOCK_DATE
    		TO_CHAR(SYSDATE, 'HH24MISS'),			-- LOCK_TIME
    		TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),	-- データ登録日時(YYYY/MM/DD HH24:MI:SS)
    		pi_program_id,					-- データ登録元プログラム
    		pi_user_id,					-- データ登録元リソース
    		TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),	-- データ更新日時(YYYY/MM/DD HH24:MI:SS)
    		pi_program_id,					-- データ更新元プログラム
    		pi_user_id					-- データ更新元リソース
  FROM
    -- 【当月入庫数取得】
    	(
    	 SELECT	ccn,
    		item,
    		revision,
    		SUM(buy_qty)	total_buy_qty				-- 当月入庫数
    	 FROM	(
    		 SELECT	ccn,
    			item,
    			revision,
    			DECODE(reason,  cn_cd_rn_RB, -1 * buy_qty,
    					cn_cd_rn_F2, -1 * buy_qty,
    							  buy_qty) buy_qty		-- 返品、値差減は(-)
    		 FROM	c_c205d
    		 -- 手書き(直材)、PO受入(直/間)						-- rec_dateはINDEXに当てるため
    		 -- 手書き(直材以外)
    		 -- 値差(増)
    		 -- 返品
    		 -- 値差(減)
    		 WHERE	TO_NUMBER(TO_CHAR(rec_date, 'YYYYMM')) = pi_target_yymm		-- 対象年月の受入が対象
    		 AND	reason	IN (cn_cd_rn_H1, cn_cd_rn_PO,				-- 手書き(直材)、PO受入
    				    cn_cd_rn_H2, cn_cd_rn_H3, cn_cd_rn_H4, cn_cd_rn_H5, cn_cd_rn_H6, cn_cd_rn_H7,
      											-- 手書き(直材以外)
    				    cn_cd_rn_F1,					-- 値差(増)
    				    cn_cd_rn_RB, cn_cd_rn_F2				-- 返品、値差(減)
    				   )
    		)
    	 GROUP BY
    		ccn,
    		item,
    		revision
    	)		rr,						-- 受入履歴_受入データ
    -- 【品目マスタ】
    	item_ccn	im,						-- 品目マスタ
    -- 【品目カタログ】
    	item		it,						-- 品目カタログ
    -- 【標準単価取得】
    	(
    	 SELECT	sc.ccn,
    		sc.item,
    		sc.revision,
    		sc.std_price		
    	 FROM	c_f201d sc,
    		(
    		 SELECT	ccn,
    			item,
    			revision,
    			MAX(eff_yymm)	eff_yymm
    		  FROM	c_f201d
    		  WHERE	eff_yymm	<= pi_target_yymm	-- 対象年月以前の受入が対象
    		  GROUP BY
    			ccn,
    			item,
    			revision
    		)	sm
    	WHERE	sc.ccn		= sm.ccn
    	AND	sc.item		= sm.item
    	AND	sc.revision	= sm.revision
    	AND	sc.eff_yymm	= sm.eff_yymm
    	)		sc,
    -- 【調整後標準単価取得】
    	(
    	 SELECT	ac.ccn,
    		ac.item,
    		ac.revision,
    		ac.adj_std_cost		
    	 FROM	c_a112d	ac,
    		(
    		 SELECT	ccn,
    			item,
    			revision,
    			MAX(effbeg_date)	effbeg_date
    		 FROM	c_a112d
    		 WHERE	buy_div		= cn_kbn_std		-- C:調整後標準単価
    		 AND	effbeg_date	<= TO_DATE(vc_m_first, 'YYYYMMDD')
    		 GROUP BY
    			ccn,
    			item,
    			revision
    		)	am
    	 WHERE	ac.buy_div	= cn_kbn_std		-- C:調整後標準単価
    	 AND	ac.ccn		= am.ccn
    	 AND	ac.item		= am.item
    	 AND	ac.revision	= am.revision
    	 AND	ac.effbeg_date	= am.effbeg_date
    	)		ac,
    -- 【在庫情報取得】→ 月次確定在庫テーブル(c_g201d)より取得
    	(
    	 SELECT	ccn,
    		item,
    		revision,
    		SUM(prv_buy_pi_count)	prv_buy_pi_count,	-- 前々月末在庫数
    		SUM(buy_frzn_oh_qty)	buy_frzn_oh_qty,	-- 前月末凍結在庫数
    		SUM(buy_adj_frz_qty)	buy_adj_frz_qty,	-- 前月末調整凍結在庫数
    		SUM(buy_pi_count)	buy_pi_count		-- 前月末最終棚卸数=前月末在庫数
    	 FROM	c_g201d
    	 WHERE	fixed_yymm	= pi_target_yymm
    	 GROUP BY
    		ccn,
    		item,
    		revision
    	)		ms
  -- 全体条件部
  WHERE	im.ccn		= rr.ccn(+)			-- 品目マスタをベースとする
  AND	im.item		= rr.item(+)
  AND	im.revision	= rr.revision(+)
  AND	im.item		= it.item(+)
  AND	im.revision	= it.revision(+)
  AND	im.make		= ' '				-- 購入品
  AND	im.ccn		= sc.ccn(+)
  AND	im.item		= sc.item(+)
  AND	im.revision	= sc.revision(+)
  AND	im.ccn		= ac.ccn(+)
  AND	im.item		= ac.item(+)
  AND	im.revision	= ac.revision(+)
  AND	im.ccn		= ms.ccn(+)
  AND	im.item		= ms.item(+)
  AND	im.revision	= ms.revision(+)
  AND	(NVL(rr.total_buy_qty, 0)	<> 0		-- 当月受入がある
   	 OR						-- または
  	 NVL(ms.buy_pi_count, 0)	<> 0)		-- 当月在庫がある
  ;

  -- 当月入庫または当月在庫がなければ処理を終了
  IF SQL%ROWCOUNT = 0 THEN

    -- 処理結果コード：正常終了を設定
    po_ret_code := c_ret_code_OK;
    -- 処理結果詳細コード：対象データ不在を設定
    po_ret_dtl_code := c_msg_cd_nodata;

    -- 処理終了
    RETURN;

  END IF;


  -- ②原材料在庫一覧購入明細データへの追加
  FOR rec_Get202 IN cur_Get202
  LOOP

    nm_202_buy_pi_count	:= rec_Get202.buy_pi_count;
    nm_202_buy_std_cost	:= rec_Get202.buy_std_cost;
    nm_202_adj_std_cost	:= rec_Get202.adj_std_cost;

    -- 明細カーソル用値セット
    vc_ccn		:=rec_Get202.ccn;
    vc_item		:=rec_Get202.item;
    vc_revision		:=rec_Get202.revision;

    vc_Total_FLG	:= '0';			-- cur_GetRecvTotalの存在フラグ

    FOR rec_GetRecvTotal IN cur_GetRecvTotal
    LOOP

      -- cur_GetRecvTotalが存在
      vc_Total_FLG	:= '1';			-- cur_GetRecvTotalの存在フラグ

      -- 購入実績加算領域、購入明細セット値領域、購入明細数セット値領域の初期化
      nm_buy_qty_acc	:= 0;
      nm_recv_count	:= 0;
      nm_Detail_count	:= 0;

      -- 購入明細部分の明細数取得 ★行数=1 かつ、購入単価別受入数合計=0 の場合のみ明細追加
      FOR rec_GetBuyDetail IN cur_GetBuyDetail_CNT
      LOOP
        nm_Detail_count	:= rec_GetBuyDetail.cnt;
      END LOOP;

      FOR rec_GetBuyDetail IN cur_GetBuyDetail
      LOOP

        -- 購入明細行が複数行 かつ buy_qty_total = 0 の場合は処理対象外
        IF nm_Detail_count >=2 AND rec_GetBuyDetail.buy_qty_total=0 THEN

          NULL;

        ELSE

          vc_exit_flg	:= '0';

          -- 受入数積算領域への退避
          nm_buy_qty_acc	:= nm_buy_qty_acc + rec_GetBuyDetail.buy_qty_total;

          -- 当月在庫を越えてしまう場合
          IF nm_202_buy_pi_count - nm_buy_qty_acc < 0 THEN

            nm_recv_count	:= nm_202_buy_pi_count - 
            			   nm_buy_qty_acc + 
            			   rec_GetBuyDetail.buy_qty_total;
            vc_exit_flg	:= '1';

          -- 当月在庫に受入総数が達しない場合
          ELSIF nm_202_buy_pi_count - nm_buy_qty_acc > 0 THEN

            nm_recv_count	:= rec_GetBuyDetail.buy_qty_total;
            vc_exit_flg	:= 'M';		-- 未達

          -- 当月在庫と受入総数が等しくなる場合
          ELSIF nm_202_buy_pi_count - nm_buy_qty_acc = 0 THEN

            nm_recv_count	:= rec_GetBuyDetail.buy_qty_total;
            vc_exit_flg	:= '1';

          END IF;

          INSERT
          INTO	c_g203d
      	    	(
          	ccn,						-- 会社コード
          	item,						-- 品目
          	revision,					-- 版数
          	fixed_div,					-- 確定区分
          	fixed_yymm,					-- 確定年月
          	buy_yymm,					-- 購入年月
          	buy_price,					-- 購入単価
          	adj_buy_price,					-- 調整後購入単価
          	buy_qty,					-- 購買単位購入数
          	buy_amt,					-- 先入先出法明細
  	  	user_alpha1,					-- USER_ALPHA1
  	  	user_alpha2,					-- USER_ALPHA2
  	  	user_alpha3,					-- USER_ALPHA3
  	  	user_num1,					-- USER_NUM1
  	  	user_num2,					-- USER_NUM2
  	  	user_num3,					-- USER_NUM3
  	  	user_date,					-- USER_DATE
  	  	user_time,					-- USER_TIME
  	  	lock_date,					-- LOCK_DATE
  	  	lock_time,					-- LOCK_TIME
  	  	insert_dtm,					-- データ登録日時(YYYY/MM/DD HH24:MI:SS)
  	  	insert_program,					-- データ登録元プログラム
  	  	insert_id,					-- データ登録元リソース
  	  	update_dtm,					-- データ更新日時(YYYY/MM/DD HH24:MI:SS)
  	  	update_program,					-- データ更新元プログラム
  	  	update_id					-- データ更新元リソース
          	)
          VALUES
          	(
          	rec_GetBuyDetail.ccn,
          	rec_GetBuyDetail.item,
          	rec_GetBuyDetail.revision,
          	rec_GetBuyDetail.fixed_div,
          	rec_GetBuyDetail.fixed_yymm,
          	rec_GetBuyDetail.rec_date_ym,
          	rec_GetBuyDetail.buy_unit_price,
          	rec_GetBuyDetail.adj_buy_price,
       	  	nm_recv_count,
          	nm_recv_count * rec_GetBuyDetail.adj_buy_price,
          	NULL,
          	NULL,
          	NULL,
          	NULL,
          	NULL,
          	NULL,
          	NULL,
          	NULL,
          	TO_DATE(TO_CHAR(SYSDATE, 'YYYY/MM/DD')),
          	TO_CHAR(SYSDATE, 'HH24MISS'),
          	TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
          	pi_program_id,
          	pi_user_id,
          	TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
          	pi_program_id,
          	pi_user_id
          	);

          IF vc_exit_flg = '1' THEN

            EXIT;

          END IF;

        END IF;

      END LOOP;

      -- 当月在庫数に総受入数が達しないままレコードがなくなった時
      -- 年月@@@/@@、標準単価で購入明細を作成
      IF vc_exit_flg = 'M' THEN

        nm_recv_count	:= nm_202_buy_pi_count - nm_buy_qty_acc;

        INSERT
        INTO	c_g203d
        	(
        	ccn,						-- 会社コード
        	item,						-- 品目
        	revision,					-- 版数
        	fixed_div,					-- 確定区分
        	fixed_yymm,					-- 確定年月
        	buy_yymm,					-- 購入年月
        	buy_price,					-- 購入単価
        	adj_buy_price,					-- 調整後購入単価
        	buy_qty,					-- 購買単位購入数
        	buy_amt,					-- 先入先出法明細
        	user_alpha1,					-- USER_ALPHA1
        	user_alpha2,					-- USER_ALPHA2
        	user_alpha3,					-- USER_ALPHA3
        	user_num1,					-- USER_NUM1
        	user_num2,					-- USER_NUM2
        	user_num3,					-- USER_NUM3
        	user_date,					-- USER_DATE
        	user_time,					-- USER_TIME
        	lock_date,					-- LOCK_DATE
        	lock_time,					-- LOCK_TIME
        	insert_dtm,					-- データ登録日時(YYYY/MM/DD HH24:MI:SS)
        	insert_program,					-- データ登録元プログラム
        	insert_id,					-- データ登録元リソース
        	update_dtm,					-- データ更新日時(YYYY/MM/DD HH24:MI:SS)
        	update_program,					-- データ更新元プログラム
        	update_id					-- データ更新元リソース
        	)
        VALUES
        	(
        	vc_ccn,
        	vc_item,
        	vc_revision,
        	pi_fixed_div,
        	pi_target_yymm,
        	cn_err_yymm,
--        	  rec_GetRecvTotal.buy_std_cost,
    		nm_202_buy_std_cost,
--        	  rec_GetRecvTotal.adj_std_cost,
    		nm_202_adj_std_cost,
        	nm_recv_count,
--        	  nm_recv_count * rec_GetRecvTotal.adj_std_cost,
        	nm_recv_count * nm_202_adj_std_cost,
        	NULL,
       		NULL,
        	NULL,
        	NULL,
        	NULL,
        	NULL,
        	NULL,
        	NULL,
        	TO_DATE(TO_CHAR(SYSDATE, 'YYYY/MM/DD')),
        	TO_CHAR(SYSDATE, 'HH24MISS'),
        	TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
        	pi_program_id,
        	pi_user_id,
        	TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
        	pi_program_id,
        	pi_user_id
        	);

      END IF;

    END LOOP;

    -- cur_GetRecvTotalが存在しない
    IF vc_Total_FLG = '0' THEN			-- cur_GetRecvTotalの存在フラグ

        nm_recv_count	:= nm_202_buy_pi_count;

        INSERT
        INTO	c_g203d
        	(
        	ccn,						-- 会社コード
        	item,						-- 品目
        	revision,					-- 版数
        	fixed_div,					-- 確定区分
        	fixed_yymm,					-- 確定年月
        	buy_yymm,					-- 購入年月
        	buy_price,					-- 購入単価
        	adj_buy_price,					-- 調整後購入単価
        	buy_qty,					-- 購買単位購入数
        	buy_amt,					-- 先入先出法明細
        	user_alpha1,					-- USER_ALPHA1
        	user_alpha2,					-- USER_ALPHA2
        	user_alpha3,					-- USER_ALPHA3
        	user_num1,					-- USER_NUM1
        	user_num2,					-- USER_NUM2
        	user_num3,					-- USER_NUM3
        	user_date,					-- USER_DATE
        	user_time,					-- USER_TIME
        	lock_date,					-- LOCK_DATE
        	lock_time,					-- LOCK_TIME
        	insert_dtm,					-- データ登録日時(YYYY/MM/DD HH24:MI:SS)
        	insert_program,					-- データ登録元プログラム
        	insert_id,					-- データ登録元リソース
        	update_dtm,					-- データ更新日時(YYYY/MM/DD HH24:MI:SS)
        	update_program,					-- データ更新元プログラム
        	update_id					-- データ更新元リソース
        	)
        VALUES
        	(
        	vc_ccn,
        	vc_item,
        	vc_revision,
        	pi_fixed_div,
        	pi_target_yymm,
        	cn_err_yymm,
    		nm_202_buy_std_cost,
    		nm_202_adj_std_cost,
        	nm_recv_count,
        	nm_recv_count * nm_202_adj_std_cost,
        	NULL,
       		NULL,
        	NULL,
        	NULL,
        	NULL,
        	NULL,
        	NULL,
        	NULL,
        	TO_DATE(TO_CHAR(SYSDATE, 'YYYY/MM/DD')),
        	TO_CHAR(SYSDATE, 'HH24MISS'),
        	TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
        	pi_program_id,
        	pi_user_id,
        	TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
        	pi_program_id,
        	pi_user_id
        	);


    END IF;

  END LOOP;


  -- ③原材料在庫一覧明細データへの追加

  -- ★本1 受入、在庫ともにあり、工場,予算単位が同じ、またはどちらかが存在しない場合
  INSERT
  INTO		c_g204d						-- ()内は帳票項目名
  SELECT	im.ccn,						-- 会社コード
    		NVL(rr.mas_loc, ms.mas_loc),			-- マスタロケーション(マスタLOC)		
    		NVL(rr.budget_group, ms.budget_group),		-- 予算単位(予算単位)
    		im.item,					-- 品目(品番)
    		im.revision,					-- 版数
    		pi_fixed_div,					-- 確定区分
    		pi_target_yymm,					-- 確定年月
    		it.description,					-- 品名(品名)
    		im.buy_um,					-- 購買単位(単位)
    		NVL(sc.std_price,0),				-- 購買単位標準単価(標準単価)
    		NVL(ac.adj_std_cost, sc.std_price),		-- 調整後購買単位標準単価(調整後標準単価)
    		NVL(ms.prv_buy_pi_count, 0),			-- 前月末購買単位棚卸数(前月末在庫数:処理対象月から見て前々月)
    		NVL(rr.total_buy_qty, 0),			-- 購買単位入庫数(当月入庫数)
    		(NVL(ms.prv_buy_pi_count, 0) + NVL(rr.total_buy_qty, 0)) - 
    		    (NVL(ms.buy_pi_count, 0) - NVL(ms.buy_frzn_oh_qty, 0) + 
    		     NVL(ms.buy_pi_count, 0)),			-- 購買単位出庫数(当月出庫数)
    		NVL(ms.buy_frzn_oh_qty, 0),			-- 購買単位凍結在庫数
    		NVL(ms.buy_adj_frz_qty, 0),			-- 購買単位調整凍結在庫数
    		NVL(ms.buy_pi_count, 0),			-- 購買単位棚卸数(当月末在庫数:処理対象月から見て前月)
    		NVL(ms.buy_pi_count, 0) - NVL(ms.buy_adj_frz_qty, 0),
    								-- 購買単位調整数(翌月出庫見合い分)
    		NVL(ms.buy_pi_count, 0) * NVL(ac.adj_std_cost, sc.std_price),
    								-- 在庫金額_標準単価(在庫金額_標準単価)
    		ap.avg_buy_price,				-- 平均購入単価(平均購入単価)
    		NULL,						-- USER_ALPHA1
    		NULL,						-- USER_ALPHA2
    		NULL,						-- USER_ALPHA3
    		NULL,						-- USER_NUM1
    		NULL,						-- USER_NUM2
    		NULL,						-- USER_NUM3
    		NULL,						-- USER_DATE
    		NULL,						-- USER_TIME
    		TO_DATE(TO_CHAR(SYSDATE, 'YYYY/MM/DD')),	-- LOCK_DATE
    		TO_CHAR(SYSDATE, 'HH24MISS'),			-- LOCK_TIME
    		TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),	-- データ登録日時(YYYY/MM/DD HH24:MI:SS)
    		pi_program_id,					-- データ登録元プログラム
    		pi_user_id,					-- データ登録元リソース
    		TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),	-- データ更新日時(YYYY/MM/DD HH24:MI:SS)
    		pi_program_id,					-- データ更新元プログラム
    		pi_user_id					-- データ更新元リソース
  FROM
    -- 【当月入庫数取得】
    	(
    	 SELECT	rr.ccn,
    		rr.mas_loc,
    		rr.budget_group,
    		rr.item,
    		rr.revision,
    		SUM(rr.buy_qty)	total_buy_qty
    	 FROM	(						-- 場合により予算単位を読み替えるためUNIONを使用
    		 -- ●予算単位の変換なし
    		 -- 【受入履歴】
    		 -- 手書き(直材)
    		 -- PO受入(直/間)
    		 -- 値差(増)
    		 -- 値差(減)
    		 SELECT	ccn,
    			mas_loc,
    			recv_no,
    			item,
    			revision,
    			location,
    			bin,
    			rec_date,
    			DECODE(reason,  cn_cd_rn_F2, -1 * buy_qty,
    							  buy_qty) buy_qty,		-- 値差減は(-)
    			budget_group
    		 FROM	c_c205d
    		 -- 手書き(直材)、PO受入(直/間)						-- rec_dateはINDEXに当てるため
    		 -- 値差(増)
    		 -- 値差(減)
    		 WHERE	TO_NUMBER(TO_CHAR(rec_date, 'YYYYMM')) = pi_target_yymm		-- 対象年月の受入が対象
    		 AND	reason	IN (cn_cd_rn_H1, cn_cd_rn_PO,				-- 手書き(直材)、PO受入
    				    cn_cd_rn_F1, cn_cd_rn_F2				-- 値差(増)、値差(減)
    				   )

    		 -- ●予算単位LOC紐付マスタによる予算単位変換
    		 -- 【受入履歴】
    		 -- 手書き(直材以外)
    		 -- 返品
    		 UNION ALL
    		 SELECT	rr.ccn,
    			rr.mas_loc,
    			rr.recv_no,
    			rr.item,
    			rr.revision,
    			rr.location,
    			rr.bin,
    			rr.rec_date,
    			DECODE(rr.reason, cn_cd_rn_RB, -1 * rr.buy_qty,
    							    rr.buy_qty) buy_qty,	-- 返品は(-)
    			bu.budget_group
    		 FROM	c_x114d bu,
    			(
    			 SELECT	ccn,
    				mas_loc,
    				recv_no,
    				item,
    				revision,
    				location,
    				bin,
    				rec_date,
    				buy_qty,
    				reason
    			 FROM	c_c205d
    			 -- 手書き(直材以外)
    			 -- 返品
    			 WHERE	TO_NUMBER(TO_CHAR(rec_date, 'YYYYMM')) = pi_target_yymm
    			 AND	reason	IN (cn_cd_rn_H2, cn_cd_rn_H3, cn_cd_rn_H4, cn_cd_rn_H5, cn_cd_rn_H6, cn_cd_rn_H7,
    											-- 手書き(直材以外)
    					    cn_cd_rn_RB					-- 返品
    					   )
    			)	rr,
    			(
    			 SELECT	rr.ccn,
    				rr.mas_loc,
    				rr.recv_no,
    				rr.item,
    				rr.revision,
    				rr.location,
    				rr.bin,
    				MAX(bu.effbeg_date)	effbeg_date
    			 FROM	c_x114d	bu,
    				(
    				 SELECT	ccn,
    					mas_loc,
    					recv_no,
    					item,
    					revision,
    					location,
    					bin,
    					rec_date
    				 FROM	c_c205d
    				 WHERE	TO_NUMBER(TO_CHAR(rec_date, 'YYYYMM')) = pi_target_yymm
    				 AND	reason	IN (cn_cd_rn_H2, cn_cd_rn_H3, cn_cd_rn_H4, cn_cd_rn_H5, cn_cd_rn_H6, cn_cd_rn_H7,
    												-- 手書き(直材以外)
    						    cn_cd_rn_RB					-- 返品
    						   )
    				)	rr
    			 WHERE	rr.ccn				= bu.ccn
    			 AND	rr.mas_loc			= bu.mas_loc
    			 AND	rr.location			= bu.location
    			 AND	rr.bin				= bu.bin
    			 AND	bu.effbeg_date			<=rr.rec_date
    			 GROUP BY
    				rr.ccn,
    				rr.mas_loc,
    				rr.recv_no,
    				rr.item,
    				rr.revision,
    				rr.location,
    				rr.bin,
    				rr.rec_date
    			)	br
    		 WHERE	bu.ccn		= br.ccn
    		 AND	bu.mas_loc	= br.mas_loc
    		 AND	bu.location	= br.location
    		 AND	bu.bin		= br.bin
    		 AND	bu.effbeg_date	= br.effbeg_date
    		 AND	rr.ccn		= br.ccn
    		 AND	rr.mas_loc	= br.mas_loc
    		 AND	rr.recv_no	= br.recv_no

    		 -- ●予算単位は"XFER_BUDGET_GROUPで読み替え
    		 -- 【受入履歴】
    		 -- なし

    		 -- ●予算単位の変換なし
    		 -- 【入出庫履歴】
    		 -- 振替取消
    		 UNION ALL
    		 SELECT	ccn,
    			mas_loc,
    			'X',					-- UNION 項目数合わせ
    			item,
    			revision,
    			location,
    			bin,
    			posting_date,
    			buy_qty,
    			budget_group
    		 FROM	c_c206d
    		 WHERE	TO_NUMBER(TO_CHAR(posting_date, 'YYYYMM')) = pi_target_yymm
    		 AND	reason		= cn_cd_rn_FC				-- 振替取消

    		 -- ●予算単位LOC紐付マスタによる予算単位変換
    		 -- 【入出庫履歴】
    		 -- 仕入先支給取消
    		 UNION ALL
    		 SELECT	rr.ccn,
    			rr.mas_loc,
    			'X',					-- UNION 項目数合わせ
    			rr.item,
    			rr.revision,
    			rr.location,
    			rr.bin,
    			rr.posting_date,
    			rr.buy_qty,
    			bu.budget_group
    		 FROM	c_x114d bu,
    			(
    			 SELECT	ccn,
    				mas_loc,
    				rec_iss_no,
    				move_tkt_num,
    				item,
    				revision,
    				location,
    				bin,
    				posting_date,
  	  			buy_qty
    			 FROM	c_c206d
    			 WHERE	TO_NUMBER(TO_CHAR(posting_date, 'YYYYMM')) = pi_target_yymm
    			 AND	reason		= cn_cd_rn_SC
    			)	rr,
    			(
    			 SELECT	rr.ccn,
    				rr.mas_loc,
    				rr.rec_iss_no,
    				rr.move_tkt_num,
    				rr.item,
    				rr.revision,
    				rr.location,
    				rr.bin,
    				rr.posting_date,
    				MAX(bu.effbeg_date)	effbeg_date
    			 FROM	c_x114d	bu,
    				(
    				 SELECT	ccn,
    					mas_loc,
    					rec_iss_no,
    					move_tkt_num,
    					item,
    					revision,
    					location,
    					bin,
    					posting_date
    				 FROM	c_c206d  				
    				 WHERE	TO_NUMBER(TO_CHAR(posting_date, 'YYYYMM')) = pi_target_yymm
    				 AND	reason		= cn_cd_rn_SC		-- 仕入先支給取消
    				)	rr
    			 WHERE	rr.ccn		= bu.ccn
    			 AND	rr.mas_loc	= bu.mas_loc
    			 AND	rr.location	= bu.location
    			 AND	rr.bin		= bu.bin
    			 AND	bu.effbeg_date	<=rr.posting_date
    			 GROUP BY
    				rr.ccn,
    				rr.mas_loc,
    				rr.rec_iss_no,
    				rr.move_tkt_num,
    				rr.item,
    				rr.revision,
    				rr.location,
    				rr.bin,
    				rr.posting_date
    			)	br
    		 WHERE	bu.ccn		= br.ccn
    		 AND	bu.mas_loc	= br.mas_loc
    		 AND	bu.location	= br.location
    		 AND	bu.bin		= br.bin
    		 AND	bu.effbeg_date	= br.effbeg_date
    		 AND	rr.ccn		= br.ccn
    		 AND	rr.mas_loc	= br.mas_loc
    		 AND	rr.rec_iss_no	= br.rec_iss_no
    		 AND	rr.move_tkt_num	= br.move_tkt_num

    		 -- ●予算単位は"XFER_BUDGET_GROUPで読み替え
    		 -- 【入出庫履歴】
    		 -- 振替移動
    		 -- HHT出庫移動(直材)
    		 UNION ALL
    		 SELECT	ccn,
    			mas_loc,
    			'X',					-- UNION 項目数合わせ
    			item,
    			revision,
    			location,
    			bin,
    			posting_date,
    			-1 * buy_qty,
    			xfer_budget_group
    		 FROM	c_c206d
    		 WHERE	TO_NUMBER(TO_CHAR(posting_date, 'YYYYMM')) = pi_target_yymm
    		 AND	reason	IN (cn_cd_rn_OT, cn_cd_rn_FT)			-- 振替移動、HHT出庫移動(直材)
    		)	rr
    	 GROUP BY
    		rr.ccn,
    		rr.mas_loc,
    		rr.budget_group,
    		rr.item,
    		rr.revision
    	)		rr,					-- 受入履歴_受入データ
    -- 【品目マスタ】
    	item_ccn	im,					-- 品目マスタ
    -- 【品目カタログ】
    	item		it,					-- 品目カタログ
    -- 【標準単価取得】
    	(
    	 SELECT	sc.ccn,
    		sc.item,
    		sc.revision,
    		sc.std_price		
    	 FROM	c_f201d sc,
    		(
    		 SELECT	ccn,
    			item,
    			revision,
    			MAX(eff_yymm)	eff_yymm
    		  FROM	c_f201d
    		  WHERE	eff_yymm	<= pi_target_yymm	-- 対象年月以前の受入が対象
    		  GROUP BY
    			ccn,
    			item,
    			revision
    		)	sm
    	WHERE	sc.ccn		= sm.ccn
     	AND	sc.item		= sm.item
    	AND	sc.revision	= sm.revision
    	AND	sc.eff_yymm	= sm.eff_yymm
    	)		sc,
    -- 【調整後標準単価取得】
    	(
    	 SELECT	ac.ccn,
    		ac.item,
    		ac.revision,
    		ac.adj_std_cost		
    	 FROM	c_a112d	ac,
    		(
    		 SELECT	ccn,
    			item,
    			revision,
    			MAX(effbeg_date)	effbeg_date
    		 FROM	c_a112d
    		 WHERE	buy_div		= cn_kbn_std			-- C:調整後標準単価
    		 AND	effbeg_date	<= TO_DATE(vc_m_first, 'YYYYMMDD')
    		 GROUP BY
    			ccn,
    			item,
    			revision
    		)	am
    	 WHERE	ac.buy_div	= cn_kbn_std			-- C:調整後標準単価
    	 AND	ac.ccn		= am.ccn
    	 AND	ac.item		= am.item
    	 AND	ac.revision	= am.revision
    	 AND	ac.effbeg_date	= am.effbeg_date
    	)		ac,
    -- 【在庫情報取得】→ 月次確定在庫テーブル(c_g201d)より取得
    	(
    	 SELECT	ccn,
  		mas_loc,					-- 工場(受入がなく在庫のみの時、使用)
  		budget_group,					-- 予算単位(受入がなく在庫のみの時、使用)
    		item,
    		revision,
    		SUM(prv_buy_pi_count)	prv_buy_pi_count,	-- 前々月末在庫数
    		SUM(buy_frzn_oh_qty)	buy_frzn_oh_qty,	-- 前月末凍結在庫数
    		SUM(buy_adj_frz_qty)	buy_adj_frz_qty,	-- 前月末調整凍結在庫数
    		SUM(buy_pi_count)	buy_pi_count		-- 前月末最終棚卸数=前月末在庫数
    	 FROM	c_g201d
    	 WHERE	fixed_yymm	= pi_target_yymm
    	 GROUP BY
    		ccn,
  		mas_loc,
  		budget_group,
    		item,
    		revision
    	)		ms,
    -- 【平均単価取得】
    	(
    	 SELECT	ccn,
    		item,
    		revision,
    		AVG(adj_buy_price)	avg_buy_price
    	 FROM	c_g203d
    	 WHERE	fixed_yymm	= pi_target_yymm
    	 AND	fixed_div	= pi_fixed_div
    	 GROUP BY
    		ccn,
    		item,
    		revision
    	)		ap
    -- 全体条件部
    WHERE	im.ccn		= rr.ccn(+)			-- 品目マスタをベースとする
    AND		im.item		= rr.item(+)
    AND		im.revision	= rr.revision(+)
    AND		im.item		= it.item(+)
    AND		im.revision	= it.revision(+)
    AND		im.make		= ' '				-- 購入品
    AND		im.ccn		= sc.ccn(+)
    AND		im.item		= sc.item(+)
    AND		im.revision	= sc.revision(+)
    AND		im.ccn		= ac.ccn(+)
    AND		im.item		= ac.item(+)
    AND		im.revision	= ac.revision(+)
    AND		im.ccn		= ms.ccn(+)
    AND		im.item		= ms.item(+)
    AND		im.revision	= ms.revision(+)
    AND		im.ccn		= ap.ccn(+)
    AND		im.item		= ap.item(+)
    AND		im.revision	= ap.revision(+)
    AND		(NVL(rr.total_buy_qty, 0)	<> 0		-- 当月受入がある
    		 OR						-- または
    		 NVL(ms.buy_pi_count, 0)	<> 0)		-- 当月在庫がある
    AND		((   rr.mas_loc	IS NOT NULL			-- 在庫と受入両方に品目が存在時
    		 AND ms.mas_loc	IS NOT NULL
    		 AND rr.ccn		= ms.ccn
    		 AND rr.mas_loc		= ms.mas_loc
    		 AND rr.budget_group	= ms.budget_group
    		 AND rr.item		= ms.item
    		 AND rr.revision	= ms.revision)
    		OR
    		 (   rr.mas_loc IS NULL				-- 在庫にのみ品目が存在時
    		 AND ms.mas_loc IS NOT NULL)
    		OR
    		 (   rr.mas_loc IS NOT NULL			-- 受入にのみ品目が存在時
    		 AND ms.mas_loc IS NULL))
    ;

  -- ★本2 受入、在庫ともにあるが工場、予算単位が異なる場合：受入数=0、在庫数<>0
  INSERT
  INTO		c_g204d						-- ()内は帳票項目名
  SELECT	DISTINCT
    		ccn,						-- 会社コード
    		mas_loc,					-- マスタロケーション(マスタLOC)		
    		budget_group,					-- 予算単位(予算単位)
    		item,						-- 品目(品番)
    		revision,					-- 版数
    		pi_fixed_div,					-- 確定区分
    		pi_target_yymm,					-- 確定年月
    		description,					-- 品名(品名)
    		buy_um,						-- 購買単位(単位)
    		std_price,					-- 購買単位標準単価(標準単価)
    		adj_std_cost,					-- 調整後購買単位標準単価(調整後標準単価)
    		prv_buy_pi_count,				-- 前月末購買単位棚卸数(前月末在庫数:処理対象月から見て前々月)
    		total_buy_qty,					-- 購買単位入庫数(当月入庫数)
    		out_qty,					-- 購買単位出庫数(当月出庫数)
    		buy_frzn_oh_qty,				-- 購買単位凍結在庫数
    		buy_adj_frz_qty,				-- 購買単位調整凍結在庫数
    		buy_pi_count,					-- 購買単位棚卸数(当月末在庫数:処理対象月から見て前月)
    		out_miai,					-- 購買単位調整数(翌月出庫見合い分)
    		std_amt,					-- 在庫金額_標準単価(在庫金額_標準単価)
    		avg_buy_price,					-- 平均購入単価(平均購入単価)
    		NULL,						-- USER_ALPHA1
    		NULL,						-- USER_ALPHA2
    		NULL,						-- USER_ALPHA3
    		NULL,						-- USER_NUM1
    		NULL,						-- USER_NUM2
    		NULL,						-- USER_NUM3
    		NULL,						-- USER_DATE
    		NULL,						-- USER_TIME
    		TO_DATE(TO_CHAR(SYSDATE, 'YYYY/MM/DD')),	-- LOCK_DATE
    		TO_CHAR(SYSDATE, 'HH24MISS'),			-- LOCK_TIME
    		TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),	-- データ登録日時(YYYY/MM/DD HH24:MI:SS)
    		pi_program_id,					-- データ登録元プログラム
    		pi_user_id,					-- データ登録元リソース
    		TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),	-- データ更新日時(YYYY/MM/DD HH24:MI:SS)
    		pi_program_id,					-- データ更新元プログラム
    		pi_user_id					-- データ更新元リソース
  FROM (
    	  SELECT
    		im.ccn,						-- 会社コード
    		ms.mas_loc,					-- マスタロケーション(マスタLOC)		
    		ms.budget_group,				-- 予算単位(予算単位)
    		im.item,					-- 品目(品番)
    		im.revision,					-- 版数
    		pi_fixed_div,					-- 確定区分
    		pi_target_yymm,					-- 確定年月
    		it.description,					-- 品名(品名)
    		im.buy_um,					-- 購買単位(単位)
    		NVL(sc.std_price,0)			std_price,	-- 購買単位標準単価(標準単価)
    		NVL(ac.adj_std_cost, sc.std_price)	adj_std_cost,	-- 調整後購買単位標準単価(調整後標準単価)
    		NVL(ms.prv_buy_pi_count, 0)	prv_buy_pi_count,	-- 前月末購買単位棚卸数(前月末在庫数:処理対象月から見て前々月)
    		NVL(rr.total_buy_qty, 0)	total_buy_qty,		-- 購買単位入庫数(当月入庫数)
    		(NVL(ms.prv_buy_pi_count, 0) + NVL(rr.total_buy_qty, 0)) - 
    		    (NVL(ms.buy_pi_count, 0) - NVL(ms.buy_frzn_oh_qty, 0) + 
    		     NVL(ms.buy_pi_count, 0))	out_qty,		-- 購買単位出庫数(当月出庫数)
    		NVL(ms.buy_frzn_oh_qty, 0)	buy_frzn_oh_qty,	-- 購買単位凍結在庫数
    		NVL(ms.buy_adj_frz_qty, 0)	buy_adj_frz_qty,	-- 購買単位調整凍結在庫数
    		NVL(ms.buy_pi_count, 0)		buy_pi_count,	-- 購買単位棚卸数(当月末在庫数:処理対象月から見て前月)
    		NVL(ms.buy_pi_count, 0) - NVL(ms.buy_adj_frz_qty, 0)
    						out_miai,	-- 購買単位調整数(翌月出庫見合い分)
    		NVL(ms.buy_pi_count, 0) * NVL(ac.adj_std_cost, sc.std_price)
    						std_amt,	-- 在庫金額_標準単価(在庫金額_標準単価)
    		ap.avg_buy_price				-- 平均購入単価(平均購入単価)
    FROM
    -- 【当月入庫数取得】
    	(
    	 SELECT	rr.ccn,
    		rr.mas_loc,
    		rr.budget_group,
    		rr.item,
    		rr.revision,
    		SUM(rr.buy_qty)	total_buy_qty
    	 FROM	(						-- 場合により予算単位を読み替えるためUNIONを使用
    		 -- ●予算単位の変換なし
    		 -- 【受入履歴】
    		 -- 手書き(直材)
    		 -- PO受入(直/間)
    		 -- 値差(増)
    		 -- 値差(減)
    		 SELECT	ccn,
    			mas_loc,
    			recv_no,
    			item,
    			revision,
    			location,
    			bin,
    			rec_date,
    			DECODE(reason,  cn_cd_rn_F2, -1 * buy_qty,
    							  buy_qty) buy_qty,		-- 値差減は(-)
    			budget_group
    		 FROM	c_c205d
    		 -- 手書き(直材)、PO受入(直/間)						-- rec_dateはINDEXに当てるため
    		 -- 値差(増)
    		 -- 値差(減)
    		 WHERE	TO_NUMBER(TO_CHAR(rec_date, 'YYYYMM')) = pi_target_yymm		-- 対象年月の受入が対象
    		 AND	reason	IN (cn_cd_rn_H1, cn_cd_rn_PO,				-- 手書き(直材)、PO受入
    				    cn_cd_rn_F1, cn_cd_rn_F2				-- 値差(増)、値差(減)
    				   )

    		 -- ●予算単位LOC紐付マスタによる予算単位変換
    		 -- 【受入履歴】
    		 -- 手書き(直材以外)
    		 -- 返品
    		 UNION ALL
    		 SELECT	rr.ccn,
    			rr.mas_loc,
    			rr.recv_no,
    			rr.item,
    			rr.revision,
    			rr.location,
    			rr.bin,
    			rr.rec_date,
    			DECODE(rr.reason, cn_cd_rn_RB, -1 * rr.buy_qty,
    							    rr.buy_qty) buy_qty,	-- 返品は(-)
    			bu.budget_group
    		 FROM	c_x114d bu,
    			(
    			 SELECT	ccn,
    				mas_loc,
    				recv_no,
    				item,
    				revision,
    				location,
    				bin,
    				rec_date,
    				buy_qty,
    				reason
    			 FROM	c_c205d
    			 -- 手書き(直材以外)
    			 -- 返品
    			 WHERE	TO_NUMBER(TO_CHAR(rec_date, 'YYYYMM')) = pi_target_yymm
    			 AND	reason	IN (cn_cd_rn_H2, cn_cd_rn_H3, cn_cd_rn_H4, cn_cd_rn_H5, cn_cd_rn_H6, cn_cd_rn_H7,
    											-- 手書き(直材以外)
    					    cn_cd_rn_RB					-- 返品
    					   )
    			)	rr,
    			(
    			 SELECT	rr.ccn,
    				rr.mas_loc,
    				rr.recv_no,
    				rr.item,
    				rr.revision,
    				rr.location,
    				rr.bin,
    				MAX(bu.effbeg_date)	effbeg_date
    			 FROM	c_x114d	bu,
    				(
    				 SELECT	ccn,
    					mas_loc,
    					recv_no,
    					item,
    					revision,
    					location,
    					bin,
    					rec_date
    				 FROM	c_c205d
    				 WHERE	TO_NUMBER(TO_CHAR(rec_date, 'YYYYMM')) = pi_target_yymm
    				 AND	reason	IN (cn_cd_rn_H2, cn_cd_rn_H3, cn_cd_rn_H4, cn_cd_rn_H5, cn_cd_rn_H6, cn_cd_rn_H7,
    												-- 手書き(直材以外)
    						    cn_cd_rn_RB					-- 返品
    						   )
    				)	rr
    			 WHERE	rr.ccn				= bu.ccn
    			 AND	rr.mas_loc			= bu.mas_loc
    			 AND	rr.location			= bu.location
    			 AND	rr.bin				= bu.bin
    			 AND	bu.effbeg_date			<=rr.rec_date
    			 GROUP BY
    				rr.ccn,
    				rr.mas_loc,
    				rr.recv_no,
    				rr.item,
    				rr.revision,
    				rr.location,
    				rr.bin,
    				rr.rec_date
    			)	br
    		 WHERE	bu.ccn		= br.ccn
    		 AND	bu.mas_loc	= br.mas_loc
    		 AND	bu.location	= br.location
    		 AND	bu.bin		= br.bin
    		 AND	bu.effbeg_date	= br.effbeg_date
    		 AND	rr.ccn		= br.ccn
    		 AND	rr.mas_loc	= br.mas_loc
    		 AND	rr.recv_no	= br.recv_no

    		 -- ●予算単位は"XFER_BUDGET_GROUPで読み替え
    		 -- 【受入履歴】
    		 -- なし

    		 -- ●予算単位の変換なし
    		 -- 【入出庫履歴】
    		 -- 振替取消
    		 UNION ALL
    		 SELECT	ccn,
    			mas_loc,
    			'X',					-- UNION 項目数合わせ
    			item,
    			revision,
    			location,
    			bin,
    			posting_date,
    			buy_qty,
    			budget_group
    		 FROM	c_c206d
    		 WHERE	TO_NUMBER(TO_CHAR(posting_date, 'YYYYMM')) = pi_target_yymm
    		 AND	reason		= cn_cd_rn_FC				-- 振替取消

    		 -- ●予算単位LOC紐付マスタによる予算単位変換
    		 -- 【入出庫履歴】
    		 -- 仕入先支給取消
    		 UNION ALL
    		 SELECT	rr.ccn,
    			rr.mas_loc,
    			'X',					-- UNION 項目数合わせ
    			rr.item,
    			rr.revision,
    			rr.location,
    			rr.bin,
    			rr.posting_date,
    			rr.buy_qty,
    			bu.budget_group
    		 FROM	c_x114d bu,
    			(
    			 SELECT	ccn,
    				mas_loc,
    				rec_iss_no,
    				move_tkt_num,
    				item,
    				revision,
    				location,
    				bin,
    				posting_date,
  	  			buy_qty
    			 FROM	c_c206d
    			 WHERE	TO_NUMBER(TO_CHAR(posting_date, 'YYYYMM')) = pi_target_yymm
    			 AND	reason		= cn_cd_rn_SC
    			)	rr,
    			(
    			 SELECT	rr.ccn,
    				rr.mas_loc,
    				rr.rec_iss_no,
    				rr.move_tkt_num,
    				rr.item,
    				rr.revision,
    				rr.location,
    				rr.bin,
    				rr.posting_date,
    				MAX(bu.effbeg_date)	effbeg_date
    			 FROM	c_x114d	bu,
    				(
    				 SELECT	ccn,
    					mas_loc,
    					rec_iss_no,
    					move_tkt_num,
    					item,
    					revision,
    					location,
    					bin,
    					posting_date
    				 FROM	c_c206d  				
    				 WHERE	TO_NUMBER(TO_CHAR(posting_date, 'YYYYMM')) = pi_target_yymm
    				 AND	reason		= cn_cd_rn_SC		-- 仕入先支給取消
    				)	rr
    			 WHERE	rr.ccn		= bu.ccn
    			 AND	rr.mas_loc	= bu.mas_loc
    			 AND	rr.location	= bu.location
    			 AND	rr.bin		= bu.bin
    			 AND	bu.effbeg_date	<=rr.posting_date
    			 GROUP BY
    				rr.ccn,
    				rr.mas_loc,
    				rr.rec_iss_no,
    				rr.move_tkt_num,
    				rr.item,
    				rr.revision,
    				rr.location,
    				rr.bin,
    				rr.posting_date
    			)	br
    		 WHERE	bu.ccn		= br.ccn
    		 AND	bu.mas_loc	= br.mas_loc
    		 AND	bu.location	= br.location
    		 AND	bu.bin		= br.bin
    		 AND	bu.effbeg_date	= br.effbeg_date
    		 AND	rr.ccn		= br.ccn
    		 AND	rr.mas_loc	= br.mas_loc
    		 AND	rr.rec_iss_no	= br.rec_iss_no
    		 AND	rr.move_tkt_num	= br.move_tkt_num

    		 -- ●予算単位は"XFER_BUDGET_GROUPで読み替え
    		 -- 【入出庫履歴】
    		 -- 振替移動
    		 -- HHT出庫移動(直材)
    		 UNION ALL
    		 SELECT	ccn,
    			mas_loc,
    			'X',					-- UNION 項目数合わせ
    			item,
    			revision,
    			location,
    			bin,
    			posting_date,
    			-1 * buy_qty,
    			xfer_budget_group
    		 FROM	c_c206d
    		 WHERE	TO_NUMBER(TO_CHAR(posting_date, 'YYYYMM')) = pi_target_yymm
    		 AND	reason	IN (cn_cd_rn_OT, cn_cd_rn_FT)			-- 振替移動、HHT出庫移動(直材)
    		)	rr
    	 GROUP BY
    		rr.ccn,
    		rr.mas_loc,
    		rr.budget_group,
    		rr.item,
    		rr.revision
    	)		rr,					-- 受入履歴_受入データ
    -- 【品目マスタ】
    	item_ccn	im,					-- 品目マスタ
    -- 【品目カタログ】
    	item		it,					-- 品目カタログ
    -- 【標準単価取得】
    	(
    	 SELECT	sc.ccn,
    		sc.item,
    		sc.revision,
    		sc.std_price		
    	 FROM	c_f201d sc,
    		(
    		 SELECT	ccn,
    			item,
    			revision,
    			MAX(eff_yymm)	eff_yymm
    		  FROM	c_f201d
    		  WHERE	eff_yymm	<= pi_target_yymm	-- 対象年月以前の受入が対象
    		  GROUP BY
    			ccn,
    			item,
    			revision
    		)	sm
    	WHERE	sc.ccn		= sm.ccn
     	AND	sc.item		= sm.item
    	AND	sc.revision	= sm.revision
    	AND	sc.eff_yymm	= sm.eff_yymm
    	)		sc,
    -- 【調整後標準単価取得】
    	(
    	 SELECT	ac.ccn,
    		ac.item,
    		ac.revision,
    		ac.adj_std_cost		
    	 FROM	c_a112d	ac,
    		(
    		 SELECT	ccn,
    			item,
    			revision,
    			MAX(effbeg_date)	effbeg_date
    		 FROM	c_a112d
    		 WHERE	buy_div		= cn_kbn_std			-- C:調整後標準単価
    		 AND	effbeg_date	<= TO_DATE(vc_m_first, 'YYYYMMDD')
    		 GROUP BY
    			ccn,
    			item,
    			revision
    		)	am
    	 WHERE	ac.buy_div	= cn_kbn_std			-- C:調整後標準単価
    	 AND	ac.ccn		= am.ccn
    	 AND	ac.item		= am.item
    	 AND	ac.revision	= am.revision
    	 AND	ac.effbeg_date	= am.effbeg_date
    	)		ac,
    -- 【在庫情報取得】→ 月次確定在庫テーブル(c_g201d)より取得
    	(
    	 SELECT	ccn,
  		mas_loc,					-- 工場(受入がなく在庫のみの時、使用)
  		budget_group,					-- 予算単位(受入がなく在庫のみの時、使用)
    		item,
    		revision,
    		SUM(prv_buy_pi_count)	prv_buy_pi_count,	-- 前々月末在庫数
    		SUM(buy_frzn_oh_qty)	buy_frzn_oh_qty,	-- 前月末凍結在庫数
    		SUM(buy_adj_frz_qty)	buy_adj_frz_qty,	-- 前月末調整凍結在庫数
    		SUM(buy_pi_count)	buy_pi_count		-- 前月末最終棚卸数=前月末在庫数
    	 FROM	c_g201d
    	 WHERE	fixed_yymm	= pi_target_yymm
    	 GROUP BY
    		ccn,
  		mas_loc,
  		budget_group,
    		item,
    		revision
    	)		ms,
    -- 【平均単価取得】
    	(
    	 SELECT	ccn,
    		item,
    		revision,
    		AVG(adj_buy_price)	avg_buy_price
    	 FROM	c_g203d
    	 WHERE	fixed_yymm	= pi_target_yymm
    	 AND	fixed_div	= pi_fixed_div
    	 GROUP BY
    		ccn,
    		item,
    		revision
    	)		ap
    -- 全体条件部
    WHERE	im.ccn		= rr.ccn(+)			-- 品目マスタをベースとする
    AND		im.item		= rr.item(+)
    AND		im.revision	= rr.revision(+)
    AND		im.item		= it.item(+)
    AND		im.revision	= it.revision(+)
    AND		im.make		= ' '				-- 購入品
    AND		im.ccn		= sc.ccn(+)
    AND		im.item		= sc.item(+)
    AND		im.revision	= sc.revision(+)
    AND		im.ccn		= ac.ccn(+)
    AND		im.item		= ac.item(+)
    AND		im.revision	= ac.revision(+)
    AND		im.ccn		= ms.ccn(+)
    AND		im.item		= ms.item(+)
    AND		im.revision	= ms.revision(+)
    AND		im.ccn		= ap.ccn(+)
    AND		im.item		= ap.item(+)
    AND		im.revision	= ap.revision(+)
    AND		(NVL(rr.total_buy_qty, 0)	<> 0		-- 当月受入がある
    		 OR						-- または
    		 NVL(ms.buy_pi_count, 0)	<> 0)		-- 当月在庫がある
    AND		(  rr.mas_loc	IS NOT NULL			-- 在庫と受入両方に品目が存在時
    		 AND ms.mas_loc	IS NOT NULL
    		 AND rr.ccn		= ms.ccn
    		 AND rr.mas_loc || rr.budget_group <> ms.mas_loc || ms.budget_group 
    		 AND rr.item		= ms.item
    		 AND rr.revision	= ms.revision
    		 AND rr.total_buy_qty	= 0
    		 AND ms.buy_pi_count	<>0)			-- 在庫のみ
    )	zz
    WHERE NOT EXISTS
    		(SELECT	'X'
    		 FROM	c_g204d	mm
    		 WHERE	mm.ccn		= zz.ccn
    		 AND	mm.mas_loc	= zz.mas_loc
    		 AND	mm.budget_group	= zz.budget_group
    		 AND	mm.item		= zz.item 
    		 AND	mm.revision	= zz.revision
    		 AND	mm.fixed_div	= pi_fixed_div
    		 AND	mm.fixed_yymm	= pi_target_yymm
    		)
    ;

  -- ★本3 受入、在庫ともにあるが工場、予算単位が異なる場合の受入データ：受入数<>0、在庫数<>0(g204に存在しないもの)
  INSERT
  INTO		c_g204d						-- ()内は帳票項目名
  SELECT	DISTINCT
    		ccn,						-- 会社コード
    		mas_loc,					-- 工場
    		budget_group,					-- 予算単位
    		item,						-- 品目(品番)
    		revision,					-- 版数
    		pi_fixed_div,					-- 確定区分
    		pi_target_yymm,					-- 確定年月
    		description,					-- 品名(品名)
    		buy_um,						-- 購買単位(単位)
    		std_price,					-- 購買単位標準単価(標準単価)
    		adj_std_cost,					-- 調整後購買単位標準単価(調整後標準単価)
    		0,						-- 前月末購買単位棚卸数(前月末在庫数:処理対象月から見て前々月)
    		total_buy_qty,					-- 購買単位入庫数(当月入庫数)
    		0,						-- 購買単位出庫数(当月出庫数)
    		0,						-- 購買単位凍結在庫数
    		0,						-- 購買単位調整凍結在庫数
    		0,						-- 購買単位棚卸数(当月末在庫数:処理対象月から見て前月)
    		0,
    								-- 購買単位調整数(翌月出庫見合い分)
    		0,
    								-- 在庫金額_標準単価(在庫金額_標準単価)
    		avg_buy_price,					-- 平均購入単価(平均購入単価)
    		NULL,						-- USER_ALPHA1
    		NULL,						-- USER_ALPHA2
    		NULL,						-- USER_ALPHA3
    		NULL,						-- USER_NUM1
    		NULL,						-- USER_NUM2
    		NULL,						-- USER_NUM3
    		NULL,						-- USER_DATE
    		NULL,						-- USER_TIME
    		TO_DATE(TO_CHAR(SYSDATE, 'YYYY/MM/DD')),	-- LOCK_DATE
    		TO_CHAR(SYSDATE, 'HH24MISS'),			-- LOCK_TIME
    		TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),	-- データ登録日時(YYYY/MM/DD HH24:MI:SS)
    		pi_program_id,					-- データ登録元プログラム
    		pi_user_id,					-- データ登録元リソース
    		TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),	-- データ更新日時(YYYY/MM/DD HH24:MI:SS)
    		pi_program_id,					-- データ更新元プログラム
    		pi_user_id					-- データ更新元リソース
  FROM (
    	  SELECT
    		im.ccn,						-- 会社コード
    		rr.mas_loc,					-- マスタロケーション(マスタLOC)		
    		rr.budget_group,				-- 予算単位(予算単位)
    		im.item,					-- 品目(品番)
    		im.revision,					-- 版数
    		pi_fixed_div,					-- 確定区分
    		pi_target_yymm,					-- 確定年月
    		it.description,					-- 品名(品名)
    		im.buy_um,					-- 購買単位(単位)
    		NVL(sc.std_price,0) std_price,			-- 購買単位標準単価(標準単価)
    		NVL(ac.adj_std_cost, sc.std_price) adj_std_cost,	-- 調整後購買単位標準単価(調整後標準単価)
    		NVL(ms.prv_buy_pi_count, 0)	   prv_buy_pi_count,	-- 前月末購買単位棚卸数(前月末在庫数:処理対象月から見て前々月)
    		NVL(rr.total_buy_qty, 0)	   total_buy_qty,	-- 購買単位入庫数(当月入庫数)
    		(NVL(ms.prv_buy_pi_count, 0) + NVL(rr.total_buy_qty, 0)) - 
    		    (NVL(ms.buy_pi_count, 0) - NVL(ms.buy_frzn_oh_qty, 0) + 
    		     NVL(ms.buy_pi_count, 0)),			-- 購買単位出庫数(当月出庫数)
    		NVL(ms.buy_frzn_oh_qty, 0),			-- 購買単位凍結在庫数
    		NVL(ms.buy_adj_frz_qty, 0),			-- 購買単位調整凍結在庫数
    		NVL(ms.buy_pi_count, 0),			-- 購買単位棚卸数(当月末在庫数:処理対象月から見て前月)
    		NVL(ms.buy_pi_count, 0) - NVL(ms.buy_adj_frz_qty, 0),
    								-- 購買単位調整数(翌月出庫見合い分)
    		NVL(ms.buy_pi_count, 0) * NVL(ac.adj_std_cost, sc.std_price),
    								-- 在庫金額_標準単価(在庫金額_標準単価)
    		ap.avg_buy_price	avg_buy_price		-- 平均購入単価(平均購入単価)
    FROM
    -- 【当月入庫数取得】
    	(
    	 SELECT	rr.ccn,
    		rr.mas_loc,
    		rr.budget_group,
    		rr.item,
    		rr.revision,
    		SUM(rr.buy_qty)	total_buy_qty
    	 FROM	(						-- 場合により予算単位を読み替えるためUNIONを使用
    		 -- ●予算単位の変換なし
    		 -- 【受入履歴】
    		 -- 手書き(直材)
    		 -- PO受入(直/間)
    		 -- 値差(増)
    		 -- 値差(減)
    		 SELECT	ccn,
    			mas_loc,
    			recv_no,
    			item,
    			revision,
    			location,
    			bin,
    			rec_date,
    			DECODE(reason,  cn_cd_rn_F2, -1 * buy_qty,
    							  buy_qty) buy_qty,		-- 値差減は(-)
    			budget_group
    		 FROM	c_c205d
    		 -- 手書き(直材)、PO受入(直/間)						-- rec_dateはINDEXに当てるため
    		 -- 値差(増)
    		 -- 値差(減)
    		 WHERE	TO_NUMBER(TO_CHAR(rec_date, 'YYYYMM')) = pi_target_yymm		-- 対象年月の受入が対象
    		 AND	reason	IN (cn_cd_rn_H1, cn_cd_rn_PO,				-- 手書き(直材)、PO受入
    				    cn_cd_rn_F1, cn_cd_rn_F2				-- 値差(増)、値差(減)
    				   )

    		 -- ●予算単位LOC紐付マスタによる予算単位変換
    		 -- 【受入履歴】
    		 -- 手書き(直材以外)
    		 -- 返品
    		 UNION ALL
    		 SELECT	rr.ccn,
    			rr.mas_loc,
    			rr.recv_no,
    			rr.item,
    			rr.revision,
    			rr.location,
    			rr.bin,
    			rr.rec_date,
    			DECODE(rr.reason, cn_cd_rn_RB, -1 * rr.buy_qty,
    							    rr.buy_qty) buy_qty,	-- 返品は(-)
    			bu.budget_group
    		 FROM	c_x114d bu,
    			(
    			 SELECT	ccn,
    				mas_loc,
    				recv_no,
    				item,
    				revision,
    				location,
    				bin,
    				rec_date,
    				buy_qty,
    				reason
    			 FROM	c_c205d
    			 -- 手書き(直材以外)
    			 -- 返品
    			 WHERE	TO_NUMBER(TO_CHAR(rec_date, 'YYYYMM')) = pi_target_yymm
    			 AND	reason	IN (cn_cd_rn_H2, cn_cd_rn_H3, cn_cd_rn_H4, cn_cd_rn_H5, cn_cd_rn_H6, cn_cd_rn_H7,
    											-- 手書き(直材以外)
    					    cn_cd_rn_RB					-- 返品
    					   )
    			)	rr,
    			(
    			 SELECT	rr.ccn,
    				rr.mas_loc,
    				rr.recv_no,
    				rr.item,
    				rr.revision,
    				rr.location,
    				rr.bin,
    				MAX(bu.effbeg_date)	effbeg_date
    			 FROM	c_x114d	bu,
    				(
    				 SELECT	ccn,
    					mas_loc,
    					recv_no,
    					item,
    					revision,
    					location,
    					bin,
    					rec_date
    				 FROM	c_c205d
    				 WHERE	TO_NUMBER(TO_CHAR(rec_date, 'YYYYMM')) = pi_target_yymm
    				 AND	reason	IN (cn_cd_rn_H2, cn_cd_rn_H3, cn_cd_rn_H4, cn_cd_rn_H5, cn_cd_rn_H6, cn_cd_rn_H7,
    												-- 手書き(直材以外)
    						    cn_cd_rn_RB					-- 返品
    						   )
    				)	rr
    			 WHERE	rr.ccn				= bu.ccn
    			 AND	rr.mas_loc			= bu.mas_loc
    			 AND	rr.location			= bu.location
    			 AND	rr.bin				= bu.bin
    			 AND	bu.effbeg_date			<=rr.rec_date
    			 GROUP BY
    				rr.ccn,
    				rr.mas_loc,
    				rr.recv_no,
    				rr.item,
    				rr.revision,
    				rr.location,
    				rr.bin,
    				rr.rec_date
    			)	br
    		 WHERE	bu.ccn		= br.ccn
    		 AND	bu.mas_loc	= br.mas_loc
    		 AND	bu.location	= br.location
    		 AND	bu.bin		= br.bin
    		 AND	bu.effbeg_date	= br.effbeg_date
    		 AND	rr.ccn		= br.ccn
    		 AND	rr.mas_loc	= br.mas_loc
    		 AND	rr.recv_no	= br.recv_no

    		 -- ●予算単位は"XFER_BUDGET_GROUPで読み替え
    		 -- 【受入履歴】
    		 -- なし

    		 -- ●予算単位の変換なし
    		 -- 【入出庫履歴】
    		 -- 振替取消
    		 UNION ALL
    		 SELECT	ccn,
    			mas_loc,
    			'X',					-- UNION 項目数合わせ
    			item,
    			revision,
    			location,
    			bin,
    			posting_date,
    			buy_qty,
    			budget_group
    		 FROM	c_c206d
    		 WHERE	TO_NUMBER(TO_CHAR(posting_date, 'YYYYMM')) = pi_target_yymm
    		 AND	reason		= cn_cd_rn_FC				-- 振替取消

    		 -- ●予算単位LOC紐付マスタによる予算単位変換
    		 -- 【入出庫履歴】
    		 -- 仕入先支給取消
    		 UNION ALL
    		 SELECT	rr.ccn,
    			rr.mas_loc,
    			'X',					-- UNION 項目数合わせ
    			rr.item,
    			rr.revision,
    			rr.location,
    			rr.bin,
    			rr.posting_date,
    			rr.buy_qty,
    			bu.budget_group
    		 FROM	c_x114d bu,
    			(
    			 SELECT	ccn,
    				mas_loc,
    				rec_iss_no,
    				move_tkt_num,
    				item,
    				revision,
    				location,
    				bin,
    				posting_date,
  	  			buy_qty
    			 FROM	c_c206d
    			 WHERE	TO_NUMBER(TO_CHAR(posting_date, 'YYYYMM')) = pi_target_yymm
    			 AND	reason		= cn_cd_rn_SC
    			)	rr,
    			(
    			 SELECT	rr.ccn,
    				rr.mas_loc,
    				rr.rec_iss_no,
    				rr.move_tkt_num,
    				rr.item,
    				rr.revision,
    				rr.location,
    				rr.bin,
    				rr.posting_date,
    				MAX(bu.effbeg_date)	effbeg_date
    			 FROM	c_x114d	bu,
    				(
    				 SELECT	ccn,
    					mas_loc,
    					rec_iss_no,
    					move_tkt_num,
    					item,
    					revision,
    					location,
    					bin,
    					posting_date
    				 FROM	c_c206d  				
    				 WHERE	TO_NUMBER(TO_CHAR(posting_date, 'YYYYMM')) = pi_target_yymm
    				 AND	reason		= cn_cd_rn_SC		-- 仕入先支給取消
    				)	rr
    			 WHERE	rr.ccn		= bu.ccn
    			 AND	rr.mas_loc	= bu.mas_loc
    			 AND	rr.location	= bu.location
    			 AND	rr.bin		= bu.bin
    			 AND	bu.effbeg_date	<=rr.posting_date
    			 GROUP BY
    				rr.ccn,
    				rr.mas_loc,
    				rr.rec_iss_no,
    				rr.move_tkt_num,
    				rr.item,
    				rr.revision,
    				rr.location,
    				rr.bin,
    				rr.posting_date
    			)	br
    		 WHERE	bu.ccn		= br.ccn
    		 AND	bu.mas_loc	= br.mas_loc
    		 AND	bu.location	= br.location
    		 AND	bu.bin		= br.bin
    		 AND	bu.effbeg_date	= br.effbeg_date
    		 AND	rr.ccn		= br.ccn
    		 AND	rr.mas_loc	= br.mas_loc
    		 AND	rr.rec_iss_no	= br.rec_iss_no
    		 AND	rr.move_tkt_num	= br.move_tkt_num

    		 -- ●予算単位は"XFER_BUDGET_GROUPで読み替え
    		 -- 【入出庫履歴】
    		 -- 振替移動
    		 -- HHT出庫移動(直材)
    		 UNION ALL
    		 SELECT	ccn,
    			mas_loc,
    			'X',					-- UNION 項目数合わせ
    			item,
    			revision,
    			location,
    			bin,
    			posting_date,
    			-1 * buy_qty,
    			xfer_budget_group
    		 FROM	c_c206d
    		 WHERE	TO_NUMBER(TO_CHAR(posting_date, 'YYYYMM')) = pi_target_yymm
    		 AND	reason	IN (cn_cd_rn_OT, cn_cd_rn_FT)			-- 振替移動、HHT出庫移動(直材)
    		)	rr
    	 GROUP BY
    		rr.ccn,
    		rr.mas_loc,
    		rr.budget_group,
    		rr.item,
    		rr.revision
    	)		rr,					-- 受入履歴_受入データ
    -- 【品目マスタ】
    	item_ccn	im,					-- 品目マスタ
    -- 【品目カタログ】
    	item		it,					-- 品目カタログ
    -- 【標準単価取得】
    	(
    	 SELECT	sc.ccn,
    		sc.item,
    		sc.revision,
    		sc.std_price		
    	 FROM	c_f201d sc,
    		(
    		 SELECT	ccn,
    			item,
    			revision,
    			MAX(eff_yymm)	eff_yymm
    		  FROM	c_f201d
    		  WHERE	eff_yymm	<= pi_target_yymm	-- 対象年月以前の受入が対象
    		  GROUP BY
    			ccn,
    			item,
    			revision
    		)	sm
    	WHERE	sc.ccn		= sm.ccn
     	AND	sc.item		= sm.item
    	AND	sc.revision	= sm.revision
    	AND	sc.eff_yymm	= sm.eff_yymm
    	)		sc,
    -- 【調整後標準単価取得】
    	(
    	 SELECT	ac.ccn,
    		ac.item,
    		ac.revision,
    		ac.adj_std_cost		
    	 FROM	c_a112d	ac,
    		(
    		 SELECT	ccn,
    			item,
    			revision,
    			MAX(effbeg_date)	effbeg_date
    		 FROM	c_a112d
    		 WHERE	buy_div		= cn_kbn_std			-- C:調整後標準単価
    		 AND	effbeg_date	<= TO_DATE(vc_m_first, 'YYYYMMDD')
    		 GROUP BY
    			ccn,
    			item,
    			revision
    		)	am
    	 WHERE	ac.buy_div	= cn_kbn_std			-- C:調整後標準単価
    	 AND	ac.ccn		= am.ccn
    	 AND	ac.item		= am.item
    	 AND	ac.revision	= am.revision
    	 AND	ac.effbeg_date	= am.effbeg_date
    	)		ac,
    -- 【在庫情報取得】→ 月次確定在庫テーブル(c_g201d)より取得
    	(
    	 SELECT	ccn,
  		mas_loc,					-- 工場(受入がなく在庫のみの時、使用)
  		budget_group,					-- 予算単位(受入がなく在庫のみの時、使用)
    		item,
    		revision,
    		SUM(prv_buy_pi_count)	prv_buy_pi_count,	-- 前々月末在庫数
    		SUM(buy_frzn_oh_qty)	buy_frzn_oh_qty,	-- 前月末凍結在庫数
    		SUM(buy_adj_frz_qty)	buy_adj_frz_qty,	-- 前月末調整凍結在庫数
    		SUM(buy_pi_count)	buy_pi_count		-- 前月末最終棚卸数=前月末在庫数
    	 FROM	c_g201d
    	 WHERE	fixed_yymm	= pi_target_yymm
    	 GROUP BY
    		ccn,
  		mas_loc,
  		budget_group,
    		item,
    		revision
    	)		ms,
    -- 【平均単価取得】
    	(
    	 SELECT	ccn,
    		item,
    		revision,
    		AVG(adj_buy_price)	avg_buy_price
    	 FROM	c_g203d
    	 WHERE	fixed_yymm	= pi_target_yymm
    	 AND	fixed_div	= pi_fixed_div
    	 GROUP BY
    		ccn,
    		item,
    		revision
    	)		ap
    -- 全体条件部
    WHERE	im.ccn		= rr.ccn(+)			-- 品目マスタをベースとする
    AND		im.item		= rr.item(+)
    AND		im.revision	= rr.revision(+)
    AND		im.item		= it.item(+)
    AND		im.revision	= it.revision(+)
    AND		im.make		= ' '				-- 購入品
    AND		im.ccn		= sc.ccn(+)
    AND		im.item		= sc.item(+)
    AND		im.revision	= sc.revision(+)
    AND		im.ccn		= ac.ccn(+)
    AND		im.item		= ac.item(+)
    AND		im.revision	= ac.revision(+)
    AND		im.ccn		= ms.ccn(+)
    AND		im.item		= ms.item(+)
    AND		im.revision	= ms.revision(+)
    AND		im.ccn		= ap.ccn(+)
    AND		im.item		= ap.item(+)
    AND		im.revision	= ap.revision(+)
    AND		(NVL(rr.total_buy_qty, 0)	<> 0		-- 当月受入がある
    		 OR						-- または
    		 NVL(ms.buy_pi_count, 0)	<> 0)		-- 当月在庫がある
    AND		(  rr.mas_loc	IS NOT NULL			-- 在庫と受入両方に品目が存在時
    		 AND ms.mas_loc	IS NOT NULL
    		 AND rr.ccn		= ms.ccn
    		 AND rr.mas_loc || rr.budget_group <> ms.mas_loc || ms.budget_group 
    		 AND rr.item		= ms.item
    		 AND rr.revision	= ms.revision
    		 AND rr.total_buy_qty	<>0
    		 AND ms.buy_pi_count	<>0)
    )	zz
    WHERE NOT EXISTS
    		(SELECT	'X'
    		 FROM	c_g204d	mm
    		 WHERE	mm.ccn		= zz.ccn
    		 AND	mm.mas_loc	= zz.mas_loc
    		 AND	mm.budget_group	= zz.budget_group
    		 AND	mm.item		= zz.item 
    		 AND	mm.revision	= zz.revision
    		 AND	mm.fixed_div	= pi_fixed_div
    		 AND	mm.fixed_yymm	= pi_target_yymm
    		)
    ;

  -- ★本4 受入、在庫ともにあるが工場、予算単位が異なる場合の在庫データ：受入数<>0、在庫数<>0(g204に存在しないもの)
  INSERT
  INTO		c_g204d						-- ()内は帳票項目名
  SELECT	DISTINCT
    		ccn,						-- 会社コード
    		mas_loc,					-- 工場
    		budget_group,					-- 予算単位
    		item,						-- 品目(品番)
    		revision,					-- 版数
    		pi_fixed_div,					-- 確定区分
    		pi_target_yymm,					-- 確定年月
    		description,					-- 品名(品名)
    		buy_um,						-- 購買単位(単位)
    		std_price,					-- 購買単位標準単価(標準単価)
    		adj_std_cost,					-- 調整後購買単位標準単価(調整後標準単価)
    		prv_buy_pi_count,				-- 前月末購買単位棚卸数(前月末在庫数:処理対象月から見て前々月)
    		0,						-- 購買単位入庫数(当月入庫数)
    		0,						-- 購買単位出庫数(当月出庫数)
    		buy_frzn_oh_qty,				-- 購買単位凍結在庫数
    		buy_adj_frz_qty,				-- 購買単位調整凍結在庫数
    		buy_pi_count,					-- 購買単位棚卸数(当月末在庫数:処理対象月から見て前月)
    		buy_adj_miai,					-- 購買単位調整数(翌月出庫見合い分)
    		std_price_zai,						-- 在庫金額_標準単価(在庫金額_標準単価)
    		avg_buy_price,					-- 平均購入単価(平均購入単価)
    		NULL,						-- USER_ALPHA1
    		NULL,						-- USER_ALPHA2
    		NULL,						-- USER_ALPHA3
    		NULL,						-- USER_NUM1
    		NULL,						-- USER_NUM2
    		NULL,						-- USER_NUM3
    		NULL,						-- USER_DATE
    		NULL,						-- USER_TIME
    		TO_DATE(TO_CHAR(SYSDATE, 'YYYY/MM/DD')),	-- LOCK_DATE
    		TO_CHAR(SYSDATE, 'HH24MISS'),			-- LOCK_TIME
    		TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),	-- データ登録日時(YYYY/MM/DD HH24:MI:SS)
    		pi_program_id,					-- データ登録元プログラム
    		pi_user_id,					-- データ登録元リソース
    		TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),	-- データ更新日時(YYYY/MM/DD HH24:MI:SS)
    		pi_program_id,					-- データ更新元プログラム
    		pi_user_id					-- データ更新元リソース
  FROM (
    	  SELECT
    		im.ccn,						-- 会社コード
    		ms.mas_loc,					-- マスタロケーション(マスタLOC)		
    		ms.budget_group,				-- 予算単位(予算単位)
    		im.item,					-- 品目(品番)
    		im.revision,					-- 版数
    		pi_fixed_div,					-- 確定区分
    		pi_target_yymm,					-- 確定年月
    		it.description,					-- 品名(品名)
    		im.buy_um,					-- 購買単位(単位)
    		NVL(sc.std_price,0) std_price,			-- 購買単位標準単価(標準単価)
    		NVL(ac.adj_std_cost, sc.std_price) adj_std_cost,	-- 調整後購買単位標準単価(調整後標準単価)
    		NVL(ms.prv_buy_pi_count, 0)	   prv_buy_pi_count,	-- 前月末購買単位棚卸数(前月末在庫数:処理対象月から見て前々月)
    		NVL(rr.total_buy_qty, 0)	   total_buy_qty,	-- 購買単位入庫数(当月入庫数)
    		(NVL(ms.prv_buy_pi_count, 0) + NVL(rr.total_buy_qty, 0)) - 
    		    (NVL(ms.buy_pi_count, 0) - NVL(ms.buy_frzn_oh_qty, 0) + 
    		     NVL(ms.buy_pi_count, 0)),				-- 購買単位出庫数(当月出庫数)
    		NVL(ms.buy_frzn_oh_qty, 0)	buy_frzn_oh_qty,	-- 購買単位凍結在庫数
    		NVL(ms.buy_adj_frz_qty, 0)	buy_adj_frz_qty,	-- 購買単位調整凍結在庫数
    		NVL(ms.buy_pi_count, 0)		buy_pi_count,		-- 購買単位棚卸数(当月末在庫数:処理対象月から見て前月)
    		NVL(ms.buy_pi_count, 0) - NVL(ms.buy_adj_frz_qty, 0)
    						buy_adj_miai,		-- 購買単位調整数(翌月出庫見合い分)
    		NVL(ms.buy_pi_count, 0) * NVL(ac.adj_std_cost, sc.std_price)
    						std_price_zai,		-- 在庫金額_標準単価(在庫金額_標準単価)
    		ap.avg_buy_price		avg_buy_price		-- 平均購入単価(平均購入単価)
    FROM
    -- 【当月入庫数取得】
    	(
    	 SELECT	rr.ccn,
    		rr.mas_loc,
    		rr.budget_group,
    		rr.item,
    		rr.revision,
    		SUM(rr.buy_qty)	total_buy_qty
    	 FROM	(						-- 場合により予算単位を読み替えるためUNIONを使用
    		 -- ●予算単位の変換なし
    		 -- 【受入履歴】
    		 -- 手書き(直材)
    		 -- PO受入(直/間)
    		 -- 値差(増)
    		 -- 値差(減)
    		 SELECT	ccn,
    			mas_loc,
    			recv_no,
    			item,
    			revision,
    			location,
    			bin,
    			rec_date,
    			DECODE(reason,  cn_cd_rn_F2, -1 * buy_qty,
    							  buy_qty) buy_qty,		-- 値差減は(-)
    			budget_group
    		 FROM	c_c205d
    		 -- 手書き(直材)、PO受入(直/間)						-- rec_dateはINDEXに当てるため
    		 -- 値差(増)
    		 -- 値差(減)
    		 WHERE	TO_NUMBER(TO_CHAR(rec_date, 'YYYYMM')) = pi_target_yymm		-- 対象年月の受入が対象
    		 AND	reason	IN (cn_cd_rn_H1, cn_cd_rn_PO,				-- 手書き(直材)、PO受入
    				    cn_cd_rn_F1, cn_cd_rn_F2				-- 値差(増)、値差(減)
    				   )

    		 -- ●予算単位LOC紐付マスタによる予算単位変換
    		 -- 【受入履歴】
    		 -- 手書き(直材以外)
    		 -- 返品
    		 UNION ALL
    		 SELECT	rr.ccn,
    			rr.mas_loc,
    			rr.recv_no,
    			rr.item,
    			rr.revision,
    			rr.location,
    			rr.bin,
    			rr.rec_date,
    			DECODE(rr.reason, cn_cd_rn_RB, -1 * rr.buy_qty,
    							    rr.buy_qty) buy_qty,	-- 返品は(-)
    			bu.budget_group
    		 FROM	c_x114d bu,
    			(
    			 SELECT	ccn,
    				mas_loc,
    				recv_no,
    				item,
    				revision,
    				location,
    				bin,
    				rec_date,
    				buy_qty,
    				reason
    			 FROM	c_c205d
    			 -- 手書き(直材以外)
    			 -- 返品
    			 WHERE	TO_NUMBER(TO_CHAR(rec_date, 'YYYYMM')) = pi_target_yymm
    			 AND	reason	IN (cn_cd_rn_H2, cn_cd_rn_H3, cn_cd_rn_H4, cn_cd_rn_H5, cn_cd_rn_H6, cn_cd_rn_H7,
    											-- 手書き(直材以外)
    					    cn_cd_rn_RB					-- 返品
    					   )
    			)	rr,
    			(
    			 SELECT	rr.ccn,
    				rr.mas_loc,
    				rr.recv_no,
    				rr.item,
    				rr.revision,
    				rr.location,
    				rr.bin,
    				MAX(bu.effbeg_date)	effbeg_date
    			 FROM	c_x114d	bu,
    				(
    				 SELECT	ccn,
    					mas_loc,
    					recv_no,
    					item,
    					revision,
    					location,
    					bin,
    					rec_date
    				 FROM	c_c205d
    				 WHERE	TO_NUMBER(TO_CHAR(rec_date, 'YYYYMM')) = pi_target_yymm
    				 AND	reason	IN (cn_cd_rn_H2, cn_cd_rn_H3, cn_cd_rn_H4, cn_cd_rn_H5, cn_cd_rn_H6, cn_cd_rn_H7,
    												-- 手書き(直材以外)
    						    cn_cd_rn_RB					-- 返品
    						   )
    				)	rr
    			 WHERE	rr.ccn				= bu.ccn
    			 AND	rr.mas_loc			= bu.mas_loc
    			 AND	rr.location			= bu.location
    			 AND	rr.bin				= bu.bin
    			 AND	bu.effbeg_date			<=rr.rec_date
    			 GROUP BY
    				rr.ccn,
    				rr.mas_loc,
    				rr.recv_no,
    				rr.item,
    				rr.revision,
    				rr.location,
    				rr.bin,
    				rr.rec_date
    			)	br
    		 WHERE	bu.ccn		= br.ccn
    		 AND	bu.mas_loc	= br.mas_loc
    		 AND	bu.location	= br.location
    		 AND	bu.bin		= br.bin
    		 AND	bu.effbeg_date	= br.effbeg_date
    		 AND	rr.ccn		= br.ccn
    		 AND	rr.mas_loc	= br.mas_loc
    		 AND	rr.recv_no	= br.recv_no

    		 -- ●予算単位は"XFER_BUDGET_GROUPで読み替え
    		 -- 【受入履歴】
    		 -- なし

    		 -- ●予算単位の変換なし
    		 -- 【入出庫履歴】
    		 -- 振替取消
    		 UNION ALL
    		 SELECT	ccn,
    			mas_loc,
    			'X',					-- UNION 項目数合わせ
    			item,
    			revision,
    			location,
    			bin,
    			posting_date,
    			buy_qty,
    			budget_group
    		 FROM	c_c206d
    		 WHERE	TO_NUMBER(TO_CHAR(posting_date, 'YYYYMM')) = pi_target_yymm
    		 AND	reason		= cn_cd_rn_FC				-- 振替取消

    		 -- ●予算単位LOC紐付マスタによる予算単位変換
    		 -- 【入出庫履歴】
    		 -- 仕入先支給取消
    		 UNION ALL
    		 SELECT	rr.ccn,
    			rr.mas_loc,
    			'X',					-- UNION 項目数合わせ
    			rr.item,
    			rr.revision,
    			rr.location,
    			rr.bin,
    			rr.posting_date,
    			rr.buy_qty,
    			bu.budget_group
    		 FROM	c_x114d bu,
    			(
    			 SELECT	ccn,
    				mas_loc,
    				rec_iss_no,
    				move_tkt_num,
    				item,
    				revision,
    				location,
    				bin,
    				posting_date,
  	  			buy_qty
    			 FROM	c_c206d
    			 WHERE	TO_NUMBER(TO_CHAR(posting_date, 'YYYYMM')) = pi_target_yymm
    			 AND	reason		= cn_cd_rn_SC
    			)	rr,
    			(
    			 SELECT	rr.ccn,
    				rr.mas_loc,
    				rr.rec_iss_no,
    				rr.move_tkt_num,
    				rr.item,
    				rr.revision,
    				rr.location,
    				rr.bin,
    				rr.posting_date,
    				MAX(bu.effbeg_date)	effbeg_date
    			 FROM	c_x114d	bu,
    				(
    				 SELECT	ccn,
    					mas_loc,
    					rec_iss_no,
    					move_tkt_num,
    					item,
    					revision,
    					location,
    					bin,
    					posting_date
    				 FROM	c_c206d  				
    				 WHERE	TO_NUMBER(TO_CHAR(posting_date, 'YYYYMM')) = pi_target_yymm
    				 AND	reason		= cn_cd_rn_SC		-- 仕入先支給取消
    				)	rr
    			 WHERE	rr.ccn		= bu.ccn
    			 AND	rr.mas_loc	= bu.mas_loc
    			 AND	rr.location	= bu.location
    			 AND	rr.bin		= bu.bin
    			 AND	bu.effbeg_date	<=rr.posting_date
    			 GROUP BY
    				rr.ccn,
    				rr.mas_loc,
    				rr.rec_iss_no,
    				rr.move_tkt_num,
    				rr.item,
    				rr.revision,
    				rr.location,
    				rr.bin,
    				rr.posting_date
    			)	br
    		 WHERE	bu.ccn		= br.ccn
    		 AND	bu.mas_loc	= br.mas_loc
    		 AND	bu.location	= br.location
    		 AND	bu.bin		= br.bin
    		 AND	bu.effbeg_date	= br.effbeg_date
    		 AND	rr.ccn		= br.ccn
    		 AND	rr.mas_loc	= br.mas_loc
    		 AND	rr.rec_iss_no	= br.rec_iss_no
    		 AND	rr.move_tkt_num	= br.move_tkt_num

    		 -- ●予算単位は"XFER_BUDGET_GROUPで読み替え
    		 -- 【入出庫履歴】
    		 -- 振替移動
    		 -- HHT出庫移動(直材)
    		 UNION ALL
    		 SELECT	ccn,
    			mas_loc,
    			'X',					-- UNION 項目数合わせ
    			item,
    			revision,
    			location,
    			bin,
    			posting_date,
    			-1 * buy_qty,
    			xfer_budget_group
    		 FROM	c_c206d
    		 WHERE	TO_NUMBER(TO_CHAR(posting_date, 'YYYYMM')) = pi_target_yymm
    		 AND	reason	IN (cn_cd_rn_OT, cn_cd_rn_FT)			-- 振替移動、HHT出庫移動(直材)
    		)	rr
    	 GROUP BY
    		rr.ccn,
    		rr.mas_loc,
    		rr.budget_group,
    		rr.item,
    		rr.revision
    	)		rr,					-- 受入履歴_受入データ
    -- 【品目マスタ】
    	item_ccn	im,					-- 品目マスタ
    -- 【品目カタログ】
    	item		it,					-- 品目カタログ
    -- 【標準単価取得】
    	(
    	 SELECT	sc.ccn,
    		sc.item,
    		sc.revision,
    		sc.std_price		
    	 FROM	c_f201d sc,
    		(
    		 SELECT	ccn,
    			item,
    			revision,
    			MAX(eff_yymm)	eff_yymm
    		  FROM	c_f201d
    		  WHERE	eff_yymm	<= pi_target_yymm	-- 対象年月以前の受入が対象
    		  GROUP BY
    			ccn,
    			item,
    			revision
    		)	sm
    	WHERE	sc.ccn		= sm.ccn
     	AND	sc.item		= sm.item
    	AND	sc.revision	= sm.revision
    	AND	sc.eff_yymm	= sm.eff_yymm
    	)		sc,
    -- 【調整後標準単価取得】
    	(
    	 SELECT	ac.ccn,
    		ac.item,
    		ac.revision,
    		ac.adj_std_cost		
    	 FROM	c_a112d	ac,
    		(
    		 SELECT	ccn,
    			item,
    			revision,
    			MAX(effbeg_date)	effbeg_date
    		 FROM	c_a112d
    		 WHERE	buy_div		= cn_kbn_std			-- C:調整後標準単価
    		 AND	effbeg_date	<= TO_DATE(vc_m_first, 'YYYYMMDD')
    		 GROUP BY
    			ccn,
    			item,
    			revision
    		)	am
    	 WHERE	ac.buy_div	= cn_kbn_std			-- C:調整後標準単価
    	 AND	ac.ccn		= am.ccn
    	 AND	ac.item		= am.item
    	 AND	ac.revision	= am.revision
    	 AND	ac.effbeg_date	= am.effbeg_date
    	)		ac,
    -- 【在庫情報取得】→ 月次確定在庫テーブル(c_g201d)より取得
    	(
    	 SELECT	ccn,
  		mas_loc,					-- 工場(受入がなく在庫のみの時、使用)
  		budget_group,					-- 予算単位(受入がなく在庫のみの時、使用)
    		item,
    		revision,
    		SUM(prv_buy_pi_count)	prv_buy_pi_count,	-- 前々月末在庫数
    		SUM(buy_frzn_oh_qty)	buy_frzn_oh_qty,	-- 前月末凍結在庫数
    		SUM(buy_adj_frz_qty)	buy_adj_frz_qty,	-- 前月末調整凍結在庫数
    		SUM(buy_pi_count)	buy_pi_count		-- 前月末最終棚卸数=前月末在庫数
    	 FROM	c_g201d
    	 WHERE	fixed_yymm	= pi_target_yymm
    	 GROUP BY
    		ccn,
  		mas_loc,
  		budget_group,
    		item,
    		revision
    	)		ms,
    -- 【平均単価取得】
    	(
    	 SELECT	ccn,
    		item,
    		revision,
    		AVG(adj_buy_price)	avg_buy_price
    	 FROM	c_g203d
    	 WHERE	fixed_yymm	= pi_target_yymm
    	 AND	fixed_div	= pi_fixed_div
    	 GROUP BY
    		ccn,
    		item,
    		revision
    	)		ap
    -- 全体条件部
    WHERE	im.ccn		= rr.ccn(+)			-- 品目マスタをベースとする
    AND		im.item		= rr.item(+)
    AND		im.revision	= rr.revision(+)
    AND		im.item		= it.item(+)
    AND		im.revision	= it.revision(+)
    AND		im.make		= ' '				-- 購入品
    AND		im.ccn		= sc.ccn(+)
    AND		im.item		= sc.item(+)
    AND		im.revision	= sc.revision(+)
    AND		im.ccn		= ac.ccn(+)
    AND		im.item		= ac.item(+)
    AND		im.revision	= ac.revision(+)
    AND		im.ccn		= ms.ccn(+)
    AND		im.item		= ms.item(+)
    AND		im.revision	= ms.revision(+)
    AND		im.ccn		= ap.ccn(+)
    AND		im.item		= ap.item(+)
    AND		im.revision	= ap.revision(+)
    AND		(NVL(rr.total_buy_qty, 0)	<> 0		-- 当月受入がある
    		 OR						-- または
    		 NVL(ms.buy_pi_count, 0)	<> 0)		-- 当月在庫がある
    AND		(  rr.mas_loc	IS NOT NULL			-- 在庫と受入両方に品目が存在時
    		 AND ms.mas_loc	IS NOT NULL
    		 AND rr.ccn		= ms.ccn
    		 AND rr.mas_loc || rr.budget_group <> ms.mas_loc || ms.budget_group 
    		 AND rr.item		= ms.item
    		 AND rr.revision	= ms.revision
    		 AND rr.total_buy_qty	<>0
    		 AND ms.buy_pi_count	<>0)
    )	zz
    WHERE NOT EXISTS
    		(SELECT	'X'
    		 FROM	c_g204d	mm
    		 WHERE	mm.ccn		= zz.ccn
    		 AND	mm.mas_loc	= zz.mas_loc
    		 AND	mm.budget_group	= zz.budget_group
    		 AND	mm.item		= zz.item 
    		 AND	mm.revision	= zz.revision
    		 AND	mm.fixed_div	= pi_fixed_div
    		 AND	mm.fixed_yymm	= pi_target_yymm
    		)
  ;


  COMMIT;

  -- 処理結果コード：正常終了を設定
  po_ret_code		:= c_ret_code_ok;
  -- 処理結果詳細コード：エラーなしを設定
  po_ret_dtl_code	:= c_ret_code_normal;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;

    IF cur_GetRecvTotal%ISOPEN THEN
      CLOSE cur_GetRecvTotal;
    END IF;

    IF cur_GetBuyDetail%ISOPEN THEN
      CLOSE cur_GetBuyDetail;
    END IF;

    IF cur_GetBuyDetail_CNT%ISOPEN THEN
      CLOSE cur_GetBuyDetail_CNT;
    END IF;

    -- 処理結果コード：異常終了を設定
    po_ret_code		:= c_ret_code_error;
    -- 処理結果詳細コード：SQLエラーを設定
    po_ret_dtl_code	:= SQLCODE;

END pr_create_material_inventory;

END C_G0102Q;
/
