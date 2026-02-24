------------------------------------------------------------------
--  ***** テーブル作成用SQLスクリプト(DLL) *****
-- 【テーブル名】
-- 　　日本語名　　：かんばん設定枚数計算結果履歴
-- 　　英名（実名）：C_S206D
--                                   2018/04/12(Thu) 18:03:05
------------------------------------------------------------------

/*****************************************************************
-- 以下は「CREATE TABLE～」文(バックアップ作成)です。【実テーブル名_BACK】
CREATE TABLE C_S206D_BACK AS SELECT * FROM C_S206D
;
*****************************************************************/

/*****************************************************************
-- 以下は「DROP TABLE～」文です。
DROP TABLE C_S206D CASCADE CONSTRAINTS
;
*****************************************************************/

--以下は「CREATE TABLE～」文です。
CREATE TABLE C_S206D (
    CCN                             VARCHAR2(6) DEFAULT ' '  NOT NULL ,     -- 会社コード
    VENDOR                          VARCHAR2(5) DEFAULT ' '  NOT NULL ,     -- 仕入先コード
    VEN_LOC                         VARCHAR2(6) DEFAULT ' '  NOT NULL ,     -- 仕入先LOC
    FACTORY_DIV                     VARCHAR2(1) DEFAULT ' '  NOT NULL ,     -- 仕入先工区
    RECV                            VARCHAR2(2) DEFAULT ' '  NOT NULL ,     -- 受入
    SHIP_LOC                        VARCHAR2(3) DEFAULT ' '  NOT NULL ,     -- 出荷場
    ITEM                            VARCHAR2(30) DEFAULT ' '  NOT NULL ,    -- 品目
    REVISION                        VARCHAR2(6) DEFAULT ' '  NOT NULL ,     -- 版数
    CALC_YYMM                       VARCHAR2(6) DEFAULT ' '  NOT NULL ,     -- 設定枚数計算年月
    CALC_REVISION                   NUMBER(6,0) DEFAULT 0  NOT NULL ,       -- 設定枚数計算版数
    START_DATE                      DATE  NOT NULL ,                        -- 計算期間開始日
    END_DATE                        DATE ,                                  -- 計算期間終了日
    ORD_QTY                         NUMBER(15,4) DEFAULT 0 ,                -- 必要数
    ORD_DAY_QTY                     NUMBER(15,4) DEFAULT 0 ,                -- 日当必要数
    OPE_DAYS                        NUMBER(2,0) DEFAULT 0 ,                 -- 稼働日数
    KAN_QTY                         NUMBER(4,0) DEFAULT 0 ,                 -- かんばん設定枚数(計算値)
    KAN_QTY_BEF                     NUMBER(4,0) DEFAULT 0 ,                 -- かんばん設定枚数(前回)
    ACM_QTY                         NUMBER(15,4) DEFAULT 0 ,                -- 収容数
    CYCLE_DAY                       NUMBER(1,0) DEFAULT 0 ,                 -- サイクル(納入日間隔)
    CYCLE_FREQ                      NUMBER(2,0) DEFAULT 0 ,                 -- サイクル(便数)
    CYCLE_AFT                       NUMBER(3,0) DEFAULT 0 ,                 -- サイクル(遅れ便数)
    SAFE_FACT                       NUMBER(3,2) DEFAULT 0 ,                 -- 安全係数
    MPS_YYMM                        VARCHAR2(6) DEFAULT ' ' ,               -- 必要数計算年月
    MPS_REVISION                    NUMBER(6,0) DEFAULT 0 ,                 -- 必要数計算版数
    DAY_CALC_DIV                    VARCHAR2(1) DEFAULT ' ' ,               -- 日当り必要数計算区分
    LINK_DATE                       DATE ,                                  -- TOPICS連携日
    USER_ALPHA1                     VARCHAR2(10) DEFAULT ' ' ,              -- ユーザ英字１
    USER_ALPHA2                     VARCHAR2(20) DEFAULT ' ' ,              -- ユーザ英字２
    USER_ALPHA3                     VARCHAR2(30) DEFAULT ' ' ,              -- ユーザ英字３
    USER_NUM1                       NUMBER(11,4) DEFAULT 0 ,                -- ユーザ数字１
    USER_NUM2                       NUMBER(13,4) DEFAULT 0 ,                -- ユーザ数字２
    USER_NUM3                       NUMBER(15,4) DEFAULT 0 ,                -- ユーザ数字３
    USER_DATE                       DATE ,                                  -- ユーザ日付
    USER_TIME                       VARCHAR2(6) DEFAULT ' ' ,               -- ユーザ時間
    LOCK_DATE                       DATE ,                                  -- タイムスタンプ日付
    LOCK_TIME                       VARCHAR2(6) DEFAULT ' ' ,               -- タイムスタンプ時刻
    INSERT_DTM                      VARCHAR2(19) DEFAULT ' ' ,              -- データ登録日時
    INSERT_PROGRAM                  VARCHAR2(30) DEFAULT ' ' ,              -- データ登録元プログラム
    INSERT_ID                       VARCHAR2(20) DEFAULT ' ' ,              -- データ登録元リソース
    UPDATE_DTM                      VARCHAR2(19) DEFAULT ' ' ,              -- データ更新日時
    UPDATE_PROGRAM                  VARCHAR2(30) DEFAULT ' ' ,              -- データ更新元プログラム
    UPDATE_ID                       VARCHAR2(20) DEFAULT ' ' )              -- データ更新元リソース
    PCTFREE 10 PCTUSED 40
    TABLESPACE DATA1
    STORAGE ( INITIAL 64014K NEXT 6402K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

COMMENT ON TABLE C_S206D IS 'かんばん設定枚数計算結果履歴';

COMMENT ON COLUMN C_S206D.CCN IS '会社コード';
COMMENT ON COLUMN C_S206D.VENDOR IS '仕入先コード';
COMMENT ON COLUMN C_S206D.VEN_LOC IS '仕入先LOC';
COMMENT ON COLUMN C_S206D.FACTORY_DIV IS '仕入先工区';
COMMENT ON COLUMN C_S206D.RECV IS '受入';
COMMENT ON COLUMN C_S206D.SHIP_LOC IS '出荷場';
COMMENT ON COLUMN C_S206D.ITEM IS '品目';
COMMENT ON COLUMN C_S206D.REVISION IS '版数';
COMMENT ON COLUMN C_S206D.CALC_YYMM IS '設定枚数計算年月';
COMMENT ON COLUMN C_S206D.CALC_REVISION IS '設定枚数計算版数';
COMMENT ON COLUMN C_S206D.START_DATE IS '計算期間開始日';
COMMENT ON COLUMN C_S206D.END_DATE IS '計算期間終了日';
COMMENT ON COLUMN C_S206D.ORD_QTY IS '必要数';
COMMENT ON COLUMN C_S206D.ORD_DAY_QTY IS '日当必要数';
COMMENT ON COLUMN C_S206D.OPE_DAYS IS '稼働日数';
COMMENT ON COLUMN C_S206D.KAN_QTY IS 'かんばん設定枚数(計算値)';
COMMENT ON COLUMN C_S206D.KAN_QTY_BEF IS 'かんばん設定枚数(前回)';
COMMENT ON COLUMN C_S206D.ACM_QTY IS '収容数';
COMMENT ON COLUMN C_S206D.CYCLE_DAY IS 'サイクル(納入日間隔)';
COMMENT ON COLUMN C_S206D.CYCLE_FREQ IS 'サイクル(便数)';
COMMENT ON COLUMN C_S206D.CYCLE_AFT IS 'サイクル(遅れ便数)';
COMMENT ON COLUMN C_S206D.SAFE_FACT IS '安全係数';
COMMENT ON COLUMN C_S206D.MPS_YYMM IS '必要数計算年月';
COMMENT ON COLUMN C_S206D.MPS_REVISION IS '必要数計算版数';
COMMENT ON COLUMN C_S206D.DAY_CALC_DIV IS '日当り必要数計算区分';
COMMENT ON COLUMN C_S206D.LINK_DATE IS 'TOPICS連携日';
COMMENT ON COLUMN C_S206D.USER_ALPHA1 IS 'ユーザ英字１';
COMMENT ON COLUMN C_S206D.USER_ALPHA2 IS 'ユーザ英字２';
COMMENT ON COLUMN C_S206D.USER_ALPHA3 IS 'ユーザ英字３';
COMMENT ON COLUMN C_S206D.USER_NUM1 IS 'ユーザ数字１';
COMMENT ON COLUMN C_S206D.USER_NUM2 IS 'ユーザ数字２';
COMMENT ON COLUMN C_S206D.USER_NUM3 IS 'ユーザ数字３';
COMMENT ON COLUMN C_S206D.USER_DATE IS 'ユーザ日付';
COMMENT ON COLUMN C_S206D.USER_TIME IS 'ユーザ時間';
COMMENT ON COLUMN C_S206D.LOCK_DATE IS 'タイムスタンプ日付';
COMMENT ON COLUMN C_S206D.LOCK_TIME IS 'タイムスタンプ時刻';
COMMENT ON COLUMN C_S206D.INSERT_DTM IS 'データ登録日時';
COMMENT ON COLUMN C_S206D.INSERT_PROGRAM IS 'データ登録元プログラム';
COMMENT ON COLUMN C_S206D.INSERT_ID IS 'データ登録元リソース';
COMMENT ON COLUMN C_S206D.UPDATE_DTM IS 'データ更新日時';
COMMENT ON COLUMN C_S206D.UPDATE_PROGRAM IS 'データ更新元プログラム';
COMMENT ON COLUMN C_S206D.UPDATE_ID IS 'データ更新元リソース';

--以下は「ALTER TABLE～(プライマリーキー追加）」文です。
ALTER TABLE C_S206D
    ADD CONSTRAINT PK_C_S206D PRIMARY KEY (CCN,VENDOR,VEN_LOC,FACTORY_DIV,RECV,SHIP_LOC,ITEM,REVISION,CALC_YYMM,CALC_REVISION,START_DATE)
    USING INDEX
    PCTFREE 10
    TABLESPACE DATA1
    STORAGE ( INITIAL 256K NEXT 256K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

