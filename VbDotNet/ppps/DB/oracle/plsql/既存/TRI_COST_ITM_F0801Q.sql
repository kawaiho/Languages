CREATE OR REPLACE TRIGGER TRI_COST_ITM_F0801Q
AFTER INSERT OR UPDATE OF USER_NUM3
ON COST_ITM
REFERENCING OLD AS OLD NEW AS NEW
FOR EACH ROW 
DECLARE
/*******************************************************************************
  タイプ : トリガー
  機能   : 原価履歴管理作成
  概要   : 原価履歴管理用データを作成する。
  名前   : TRI_COST_ITM_F0801Q
  履歴   :						
    2011/04/21  FJCL)T.ITOU  新規作成  V1.001
    2015/06/01  FW  )T.ITOU  更新　　  V1.002
                COST_ITM更新時履歴は、無条件に当月1日適用として登録するように変更
*******************************************************************************/																		

  -- 変数
  nm_eff_yymm		NUMBER(6);
  dt_eff_date		DATE;
  nm_ASOF_yymm		NUMBER(6);
  nm_NEXT_yymm		NUMBER(6);
  dt_X9101Q_date	DATE;

  -- 定数
  cn_BCR_STD		COST_ITM.BCR_TYPE%TYPE		:= 'STD';
  pi_program_id		C_F201D.INSERT_PROGRAM%TYPE	:='F0801Q';
  pi_user_id		C_F201D.INSERT_ID%TYPE		:='trigger';

-------------------------------------------------------------------------------
--	標準原価履歴情報取得カーソル
-------------------------------------------------------------------------------
  CURSOR cur_STD_Rireki IS
  SELECT	ccn,
  		item,
  		revision,
  		eff_yymm
  FROM		c_f201D
  WHERE		ccn		= :NEW.CCN
  AND		item		= :NEW.ITEM
  AND		revision	= :NEW.REVISION
  AND		eff_yymm	= nm_eff_yymm
  ;

  rec_STD_Rireki		cur_STD_Rireki%ROWTYPE;


BEGIN

  -- 共通関数よりCCN_TGまたは業務日付を取得
  SELECT	TRUNC(c_x9101q.fn_get_peve_date(:NEW.CCN)) AS business_date
  INTO		dt_X9101Q_date
  FROM		DUAL
  ;

  -- CCN_TGまたは業務日付から当月を算出
  nm_ASOF_yymm	:= TO_NUMBER(TO_CHAR(dt_X9101Q_date, 'YYYYMM'));
  -- CCN_TGまたは業務日付から翌月を算出
  nm_NEXT_yymm	:= TO_NUMBER(TO_CHAR(ADD_MONTHS(dt_X9101Q_date, 1), 'YYYYMM'));

  /* 2015-06-01  FW)T.ITOU  mod-start     V1.002 */
  -- OLD="STD"、 NEW="STD"の場合は更新とする→当月切替とする
  ---- OLD="STD"、 NEW="STD"の場合は更新とする→翌月切替とする
  /* 2015-06-01  FW)T.ITOU  mod-end       V1.002 */
  IF :OLD.BCR_TYPE = cn_BCR_STD AND :NEW.BCR_TYPE = cn_BCR_STD THEN

    -- 標準原価履歴情報存在チェックカーソルオープン
  /* 2015-06-01  FW)T.ITOU  mod-start     V1.002 */
    -- OLD="STD"、 NEW="STD"の場合は更新とする→当月切替とする
    nm_eff_yymm	:= nm_ASOF_yymm;
    --nm_eff_yymm	:= nm_NEXT_yymm;
  /* 2015-06-01  FW)T.ITOU  mod-end       V1.002 */
    dt_eff_date	:= TO_DATE(nm_eff_yymm * 100 + 1, 'YYYYMMDD');

    OPEN  cur_STD_Rireki;
    FETCH cur_STD_Rireki INTO rec_STD_Rireki;

    IF cur_STD_Rireki%NOTFOUND THEN

      INSERT
      INTO	c_f201D
        	(
        	ccn,						-- 会社コード
        	item,						-- 品目
        	revision,					-- 版数
        	eff_yymm,					-- 有効開始日
        	switch_date,					-- 切替日
        	std_price,					-- 購買単位標準単価
--        	  old_price,					-- (旧)購買単位標準単価 (参考項目)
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
        	:NEW.CCN,
        	:NEW.ITEM,
        	:NEW.REVISION,
        	nm_eff_yymm,
        	dt_eff_date,
        	:NEW.USER_NUM3,
--        	  :OLD.USER_NUM3,
        	NULL,
        	NULL,
        	NULL,
        	NULL,
        	NULL,
        	NULL,
        	NULL,
        	NULL,
        	TRUNC(SYSDATE),
        	TO_CHAR(SYSDATE, 'HH24MISS'),
        	TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
        	pi_program_id,
        	pi_user_id,
        	TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
        	pi_program_id,
        	pi_user_id
        	)
      ;

    ELSE

      UPDATE	c_f201D
      SET	switch_date	= dt_eff_date,
        	std_price	= :NEW.USER_NUM3,
--        	  old_price	= :OLD.USER_NUM3
        	lock_date	= TRUNC(SYSDATE),				-- LOCK_DATE
        	lock_time	= TO_CHAR(SYSDATE, 'HH24MISS'),			-- LOCK_TIME
        	update_dtm	= TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),	-- データ更新日時(YYYY/MM/DD HH24:MI:SS)
        	update_program	= pi_program_id,				-- データ更新元プログラム
        	update_id	= pi_user_id					-- データ更新元リソース
      WHERE	ccn		= :NEW.CCN
      AND	item		= :NEW.ITEM
      AND	revision	= :NEW.REVISION
      AND	eff_yymm	= nm_eff_yymm
      ;

    END IF;

    IF cur_STD_Rireki%ISOPEN THEN
      CLOSE cur_STD_Rireki;
    END IF;

  END IF;

  -- OLD=NULL、 NEW="STD"の場合は新規追加とする→当月切替とする
  IF :OLD.BCR_TYPE IS NULL AND :NEW.BCR_TYPE = cn_BCR_STD THEN

    -- 標準原価履歴情報存在チェックカーソルオープン
    nm_eff_yymm	:= nm_ASOF_yymm;
    dt_eff_date	:= TO_DATE(nm_eff_yymm * 100 + 1, 'YYYYMMDD');

    OPEN  cur_STD_Rireki;
    FETCH cur_STD_Rireki INTO rec_STD_Rireki;

    IF cur_STD_Rireki%NOTFOUND THEN

      INSERT
      INTO	c_f201D
        	(
        	ccn,						-- 会社コード
        	item,						-- 品目
        	revision,					-- 版数
        	eff_yymm,					-- 有効開始日
        	switch_date,					-- 切替日
        	std_price,					-- 購買単位標準単価
--        	  old_price,					-- (旧)購買単位標準単価 (参考項目)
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
        	:NEW.CCN,
        	:NEW.ITEM,
        	:NEW.REVISION,
        	nm_eff_yymm,
        	dt_eff_date,
        	:NEW.USER_NUM3,
--        	  :OLD.USER_NUM3,
        	NULL,
        	NULL,
        	NULL,
        	NULL,
        	NULL,
        	NULL,
        	NULL,
        	NULL,
        	TRUNC(SYSDATE),
        	TO_CHAR(SYSDATE, 'HH24MISS'),
        	TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
        	pi_program_id,
        	pi_user_id,
        	TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
        	pi_program_id,
        	pi_user_id
        	)
      ;

    ELSE

      UPDATE	c_f201D
      SET	switch_date	= dt_eff_date,
        	std_price	= :NEW.USER_NUM3,
--        	  old_price	= :OLD.USER_NUM3
        	lock_date	= TRUNC(SYSDATE),				-- LOCK_DATE
        	lock_time	= TO_CHAR(SYSDATE, 'HH24MISS'),			-- LOCK_TIME
        	update_dtm	= TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),	-- データ更新日時(YYYY/MM/DD HH24:MI:SS)
        	update_program	= pi_program_id,				-- データ更新元プログラム
        	update_id	= pi_user_id					-- データ更新元リソース
      WHERE	ccn		= :NEW.CCN
      AND	item		= :NEW.ITEM
      AND	revision	= :NEW.REVISION
      AND	eff_yymm	= nm_eff_yymm
      ;

    END IF;

  END IF;

  IF cur_STD_Rireki%ISOPEN THEN
    CLOSE cur_STD_Rireki;
  END IF;


EXCEPTION

  WHEN OTHERS THEN
    IF cur_STD_Rireki%ISOPEN THEN
      CLOSE cur_STD_Rireki;
    END IF;


END;
/
