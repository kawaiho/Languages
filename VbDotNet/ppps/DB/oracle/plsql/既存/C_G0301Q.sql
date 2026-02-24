CREATE OR REPLACE PACKAGE C_G0301Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 月次確定在庫作成
  概要   : 月次確定在庫を作成する。
  名前   : C_G0301Q
  履歴   :						
    2011/04/21  FJCL)T.ITOU  新規作成  V1.001
*******************************************************************************/																		

  -- プロシージャ、関数宣言
  PROCEDURE pr_create_monthly_inventory(
    p_process_id	IN	VARCHAR2,		-- プロセスID
    p_user_id		IN	VARCHAR2,		-- ユーザID
    p_program_id	IN	VARCHAR2,		-- プログラムID
    p_ccn		IN	VARCHAR2,		-- 会社コード
    p_pi_group		IN	VARCHAR2,		-- 棚卸実施単位
    p_ret_code		OUT	NUMBER,			-- 処理結果コード
    p_ret_dtl_code	OUT	VARCHAR2		-- 処理結果詳細コード
  );	

  -- 処理結果コード
  c_ret_code_ok		CONSTANT NUMBER(1)  := 0;	-- 戻り値_正常終了：0
  c_ret_code_commit	CONSTANT NUMBER(1)  := 1;	-- 戻り値_本締めデータ作成済み：1
  c_ret_code_error	CONSTANT NUMBER(1)  := 2;	-- 戻り値_異常終了：2
  c_ret_code_normal	CONSTANT VARCHAR2(1):= NULL;	-- 正常値
  c_msg_cd_nodata	CONSTANT VARCHAR2(5):= 'W0306';	-- 検索条件に該当するデータはありません。条件を変更してください。

END C_G0301Q;
/

CREATE OR REPLACE PACKAGE BODY C_G0301Q
IS
/*******************************************************************************
  タイプ : パッケージ本体
  機能   : 月次確定在庫作成
  概要   : 月次確定在庫を作成する。
  名前   : C_G0301Q
  履歴   :
    2011/04/21  FJCL)T.ITOU  新規作成
*******************************************************************************/																		


PROCEDURE pr_create_monthly_inventory(
  p_process_id		IN	VARCHAR2,	-- プロセスID
  p_user_id		IN	VARCHAR2,	-- ユーザID
  p_program_id		IN	VARCHAR2,	-- プログラムID
  p_ccn			IN	VARCHAR2,	-- 会社コード
  p_pi_group		IN	VARCHAR2,	-- 棚卸実施単位
  p_ret_code		OUT	NUMBER,		-- 処理結果コード
  p_ret_dtl_code	OUT	VARCHAR2	-- 処理結果詳細コード
)
IS
/*******************************************************************************
  タイプ : プロシジャ
  機能   : 月次確定在庫作成
  概要   : 月次確定在庫を作成する。
  名前   : pr_create_monthly_inventory
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id      : IN  プロセスID
    p_user_id         : IN  ユーザID
    p_program_id      : IN  プログラムID
    p_ccn             : IN  会社コード
    p_pi_group        : IN  棚卸実施単位
    p_ret_code        : OUT 処理結果コード
    p_ret_dtl_code    : OUT 処理結果詳細コード
*******************************************************************************/


  -- 変数
  nm_row_count		NUMBER		:= 0;				-- レコードカウント
  nm_target_yymm	NUMBER		:= 0;				-- 対象年月
  nm_pre_target_yymm	NUMBER		:= 0;				-- 対象年月の前月
  nm_no_data		NUMBER		:= 0;				-- 処理対象なし


  -- 月次確定在庫カーソル
  CURSOR cur_Get201 IS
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
  		pp.p_buy_pi_count,				-- 前月末棚卸数の合計
  		pi.s_buy_frzn_oh_qty,				-- 凍結在庫の合計
  		pi.s_buy_adj_frz_qty,				-- 調整後凍結在庫の合計
  		pi.s_buy_pi_count				-- 棚卸数の合計
    FROM	(						-- 今月末在庫
  		 SELECT	pt.ccn,						-- 会社コード
  			pt.mas_loc,					-- マスタロケーション
  			po.budget_group,				-- 予算単位
  			pt.item,					-- 品目
  			pt.revision,					-- 版数
  			pt.location,					-- ロケーション
  			pt.bin,						-- 棚
  			nm_target_yymm		fixed_yymm,		-- 対象年月
  			po.stock_um,					-- 在庫単位
  			po.std_cost,					-- 標準原価
  			po.buy_um,					-- 購買単位
  			po.buy_um_scalar,				-- 購買単位変換係数
  			po.buy_std_cost,				-- 購買単位標準原価
  			SUM(po.buy_frzn_oh_qty)	s_buy_frzn_oh_qty,	-- 凍結在庫の合計
  			SUM(po.buy_adj_frz_qty)	s_buy_adj_frz_qty,	-- 調整後凍結在庫の合計
  			SUM(po.buy_pi_count)	s_buy_pi_count		-- 棚卸数の合計
  		 FROM	c_h101d pg,					-- 棚卸実施単位マスタ
  			c_h102d pl,					-- LOC棚卸実施単位紐付マスタ
  			pi_tag  pt,					-- 棚卸原票
  			c_h203d po					-- 外付棚卸原票
  		 WHERE	pg.ccn		= p_ccn				-- 会社コード
  		 AND	pg.pi_group	= p_pi_group			-- 棚卸実施単位
  		 AND	pg.ccn		= pl.ccn
  		 AND	pg.pi_group	= pl.pi_group
  		 AND	pl.ccn		= pt.ccn
  		 AND	pl.mas_loc	= pt.mas_loc
  		 AND	pl.pi_cycle	= pt.pi_cycle
  		 AND	pt.ccn		= po.ccn
  		 AND	pt.mas_loc	= po.mas_loc
  		 AND	pt.pi_cycle	= po.pi_cycle
  		 AND	pt.pi_tag	= po.pi_tag
  		 AND	pt.pi_void_tag	<> 'Y'				-- 棚卸対象
  		 AND	pt.item		<> ' '				-- 品目あり
  		 GROUP BY
  			pt.ccn,
  			pt.mas_loc,
  			po.budget_group,
  			pt.item,
  			pt.revision,
  			pt.location,
  			pt.bin,
  			po.stock_um,
  			po.std_cost,
  			po.buy_um,
  			po.buy_um_scalar,
  			po.buy_std_cost
  		) pi,
  		(							-- 前月末在庫
  		 SELECT	ccn,						-- 会社コード
  			mas_loc,					-- マスタロケーション
  			budget_group,					-- 予算単位
  			item,						-- 品目
  			revision,					-- 版数
  			location,					-- ロケーション
  			bin,						-- 棚
  			SUM(buy_pi_count) p_buy_pi_count		-- 前月末棚卸数の合計
  		 FROM	c_g201d						-- 月次確定在庫テーブル
  		 WHERE	fixed_yymm	= nm_pre_target_yymm		-- 対象前年月
  		 GROUP BY
  			ccn,
  			mas_loc,
  			budget_group,
  			item,
  			revision,
  			location,
  			bin
  		) pp
    WHERE EXISTS	(SELECT	'X'
  			 FROM	C_G201D	pc
  			 WHERE	pi.ccn		= pc.ccn
  			 AND	pi.mas_loc	= pc.mas_loc
  			 AND	pi.budget_group	= pc.budget_group
  			 AND	pi.item		= pc.item
  			 AND	pi.revision	= pc.revision
  			 AND	pi.location	= pc.location
  			 AND	pi.bin		= pc.bin
  			 AND	pi.fixed_yymm	= pc.fixed_yymm
  			)
    AND	pi.ccn		= pp.ccn(+)
    AND	pi.mas_loc	= pp.mas_loc(+)
    AND	pi.budget_group	= pp.budget_group(+)
    AND	pi.item		= pp.item(+)
    AND	pi.revision	= pp.revision(+)
    AND	pi.location	= pp.location(+)
    AND	pi.bin		= pp.bin(+)
  ;


BEGIN

  p_ret_code		:= 0;		-- 処理結果コード
  p_ret_dtl_code	:= '0';		-- 処理結果詳細コード
  nm_no_data		:= 0;		-- 処理対象なし

  -- 月次確定在庫データ作成済み確認(棚卸原票発行済み前提)
  SELECT	TO_NUMBER(TO_CHAR(ADD_MONTHS(pi_start_date, -1), 'YYYYMM')),
  		TO_NUMBER(TO_CHAR(ADD_MONTHS(pi_start_date, -2), 'YYYYMM'))
  INTO		nm_target_yymm,
  		nm_pre_target_yymm
  FROM		c_h101d						-- 棚卸実施単位マスタ
  WHERE		ccn		= p_ccn				-- 会社コード
  AND		pi_group	= p_pi_group			-- 棚卸実施単位
  ;


  -- ①-1 月次確定在庫への更新(まず更新)
  FOR rec_Get201 IN cur_Get201
  LOOP
    UPDATE	c_g201d	kz
    SET		kz.stock_um		= rec_Get201.stock_um,			-- 在庫単位
    		kz.std_cost		= rec_Get201.std_cost,			-- 標準原価
    		kz.buy_um		= rec_Get201.buy_um,			-- 購買単位
    		kz.buy_um_scalar	= rec_Get201.buy_um_scalar,		-- 購買単位変換係数
    		kz.buy_std_cost		= rec_Get201.buy_std_cost,		-- 購買単位標準原価
    		kz.prv_buy_pi_count	= rec_Get201.p_buy_pi_count,		-- 前月末棚卸数の合計
    		kz.buy_frzn_oh_qty	= rec_Get201.s_buy_frzn_oh_qty,		-- 凍結在庫の合計
    		kz.buy_adj_frz_qty	= rec_Get201.s_buy_adj_frz_qty,		-- 調整後凍結在庫の合計
    		kz.buy_pi_count		= rec_Get201.s_buy_pi_count,		-- 棚卸数の合計
		kz.lock_date		= TRUNC(SYSDATE),			-- LOCK_DATE
		kz.lock_time		= TO_CHAR(SYSDATE, 'HH24MISS'),		-- LOCK_TIME
		kz.update_dtm		= TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),	-- データ更新日時(YYYY/MM/DD HH24:MI:SS)
		kz.update_program	= p_program_id,					-- データ更新元プログラム
		kz.update_id		= p_user_id					-- データ更新元リソース
    WHERE	kz.ccn			= rec_Get201.ccn
    AND		kz.mas_loc		= rec_Get201.mas_loc
    AND		kz.budget_group		= rec_Get201.budget_group
    AND		kz.item			= rec_Get201.item
    AND		kz.revision		= rec_Get201.revision
    AND		kz.location		= rec_Get201.location
    AND		kz.bin			= rec_Get201.bin
    AND		kz.fixed_yymm		= rec_Get201.fixed_yymm
    ;

    -- 対象データがある場合
    IF SQL%ROWCOUNT <> 0 THEN

      nm_no_data	:= 1;		-- 処理対象あり

    END IF;

  END LOOP
  ;

  -- ①-2 月次確定在庫への追加(次になかったものを追加)
  INSERT
  INTO	c_g201d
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
  		pp.p_buy_pi_count,				-- 前月末棚卸数の合計
  		pi.s_buy_frzn_oh_qty,				-- 凍結在庫の合計
  		pi.s_buy_adj_frz_qty,				-- 調整後凍結在庫の合計
  		pi.s_buy_pi_count,				-- 棚卸数の合計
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
		p_program_id,					-- データ登録元プログラム
		p_user_id,					-- データ登録元リソース
		TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),	-- データ更新日時(YYYY/MM/DD HH24:MI:SS)
		p_program_id,					-- データ更新元プログラム
		p_user_id					-- データ更新元リソース
  FROM 		(						-- 今月末在庫
  		 SELECT	pt.ccn,						-- 会社コード
  			pt.mas_loc,					-- マスタロケーション
  			po.budget_group,				-- 予算単位
  			pt.item,					-- 品目
  			pt.revision,					-- 版数
  			pt.location,					-- ロケーション
  			pt.bin,						-- 棚
  			nm_target_yymm		fixed_yymm,		-- 対象年月
  			po.stock_um,					-- 在庫単位
  			po.std_cost,					-- 標準原価
  			po.buy_um,					-- 購買単位
  			po.buy_um_scalar,				-- 購買単位変換係数
  			po.buy_std_cost,				-- 購買単位標準原価
  			SUM(po.buy_frzn_oh_qty)	s_buy_frzn_oh_qty,	-- 凍結在庫の合計
  			SUM(po.buy_adj_frz_qty)	s_buy_adj_frz_qty,	-- 調整後凍結在庫の合計
  			SUM(po.buy_pi_count)	s_buy_pi_count		-- 棚卸数の合計
  		 FROM	c_h101d pg,					-- 棚卸実施単位マスタ
  			c_h102d pl,					-- LOC棚卸実施単位紐付マスタ
  			pi_tag  pt,					-- 棚卸原票
  			c_h203d po					-- 外付棚卸原票
  		 WHERE	pg.ccn		= p_ccn				-- 会社コード
  		 AND	pg.pi_group	= p_pi_group			-- 棚卸実施単位
  		 AND	pg.ccn		= pl.ccn
  		 AND	pg.pi_group	= pl.pi_group
  		 AND	pl.ccn		= pt.ccn
  		 AND	pl.mas_loc	= pt.mas_loc
  		 AND	pl.pi_cycle	= pt.pi_cycle
  		 AND	pt.ccn		= po.ccn
  		 AND	pt.mas_loc	= po.mas_loc
  		 AND	pt.pi_cycle	= po.pi_cycle
  		 AND	pt.pi_tag	= po.pi_tag
  		 AND	pt.pi_void_tag	<> 'Y'				-- 棚卸対象
  		 AND	pt.item		<> ' '				-- 品目あり
  		 GROUP BY
  			pt.ccn,
  			pt.mas_loc,
  			po.budget_group,
  			pt.item,
  			pt.revision,
  			pt.location,
  			pt.bin,
  			po.stock_um,
  			po.std_cost,
  			po.buy_um,
  			po.buy_um_scalar,
  			po.buy_std_cost
  		) pi,
  		(							-- 前月末在庫
  		 SELECT	ccn,						-- 会社コード
  			mas_loc,					-- マスタロケーション
  			budget_group,					-- 予算単位
  			item,						-- 品目
  			revision,					-- 版数
  			location,					-- ロケーション
  			bin,						-- 棚
  			SUM(buy_pi_count) p_buy_pi_count		-- 前月末棚卸数の合計
  		 FROM	c_g201d						-- 月次確定在庫テーブル
  		 WHERE	fixed_yymm	= nm_pre_target_yymm		-- 対象前年月
  		 GROUP BY
  			ccn,
  			mas_loc,
  			budget_group,
  			item,
  			revision,
  			location,
  			bin
  		) pp
  WHERE NOT EXISTS	(SELECT	'X'
  			 FROM	C_G201D	pc
  			 WHERE	pi.ccn		= pc.ccn
  			 AND	pi.mas_loc	= pc.mas_loc
  			 AND	pi.budget_group	= pc.budget_group
  			 AND	pi.item		= pc.item
  			 AND	pi.revision	= pc.revision
  			 AND	pi.location	= pc.location
  			 AND	pi.bin		= pc.bin
  			 AND	pi.fixed_yymm	= pc.fixed_yymm
  			)
  AND	pi.ccn		= pp.ccn(+)
  AND	pi.mas_loc	= pp.mas_loc(+)
  AND	pi.budget_group	= pp.budget_group(+)
  AND	pi.item		= pp.item(+)
  AND	pi.revision	= pp.revision(+)
  AND	pi.location	= pp.location(+)
  AND	pi.bin		= pp.bin(+)
  ;

  -- 対象データがない場合は、メッセージ渡し
  IF SQL%ROWCOUNT = 0 AND nm_no_data = 0 THEN

    -- 処理結果コード：正常終了を設定
    p_ret_code := c_ret_code_OK;
    -- 処理結果詳細コード：対象データ不在を設定
    p_ret_dtl_code := c_msg_cd_nodata;

    -- 処理終了
    RETURN;

  END IF;


  COMMIT;

  -- 処理結果コード：正常終了を設定
  p_ret_code		:= c_ret_code_ok;
  -- 処理結果詳細コード：エラーなしを設定
  p_ret_dtl_code	:= c_ret_code_normal;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;

    -- 処理結果コード：異常終了を設定
    p_ret_code		:= c_ret_code_error;
    -- 処理結果詳細コード：SQLエラーを設定
    p_ret_dtl_code	:= SQLCODE;

END pr_create_monthly_inventory;

END C_G0301Q;
/
