------------------------------------------------------------------
--  ***** テーブル作成用SQLスクリプト(DLL) *****
-- 【テーブル名】
-- 　　日本語名　　：手配かんばん設定枚数
-- 　　英名（実名）：C_S102D
--                                   2018/04/12(Thu) 18:02:54
------------------------------------------------------------------

/*****************************************************************
-- 以下は「CREATE TABLE～」文(バックアップ作成)です。【実テーブル名_BACK】
CREATE TABLE C_S102D_BACK AS SELECT * FROM C_S102D
;
*****************************************************************/

/*****************************************************************
-- 以下は「DROP TABLE～」文です。
DROP TABLE C_S102D CASCADE CONSTRAINTS
;
*****************************************************************/

--以下は「CREATE TABLE～」文です。
CREATE TABLE C_S102D (
    CCN                             VARCHAR2(6) DEFAULT ' '  NOT NULL ,     -- 会社コード
    VENDOR                          VARCHAR2(5) DEFAULT ' '  NOT NULL ,     -- 仕入先コード
    VEN_LOC                         VARCHAR2(6) DEFAULT ' '  NOT NULL ,     -- 仕入先LOC
    FACTORY_DIV                     VARCHAR2(1) DEFAULT ' '  NOT NULL ,     -- 仕入先工区
    RECV                            VARCHAR2(2) DEFAULT ' '  NOT NULL ,     -- 受入
    SHIP_LOC                        VARCHAR2(3) DEFAULT ' '  NOT NULL ,     -- 出荷場
    ITEM                            VARCHAR2(30) DEFAULT ' '  NOT NULL ,    -- 品目
    REVISION                        VARCHAR2(6) DEFAULT ' '  NOT NULL ,     -- 版数
    EFFBEG_DATE                     DATE  NOT NULL ,                        -- 適用開始日
    EFFEND_DATE                     DATE ,                                  -- 適用終了日
    KANBAN_QTY                      NUMBER(4,0) DEFAULT 0 ,                 -- 次回設定枚数
    PRODUCT_QTY                     NUMBER(8,0) DEFAULT 0 ,                 -- 次回設定数量
    CALC_YYMM                       VARCHAR2(6) DEFAULT ' ' ,               -- 設定枚数計算年月
    CALC_REVISION                   NUMBER(6,0) DEFAULT 0 ,                 -- 設定枚数計算版数
    MENT_DIV                        NUMBER(1,0) DEFAULT 0 ,                 -- メンテナンス区分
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
    STORAGE ( INITIAL 10928K NEXT 1093K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

COMMENT ON TABLE C_S102D IS '手配かんばん設定枚数';

COMMENT ON COLUMN C_S102D.CCN IS '会社コード';
COMMENT ON COLUMN C_S102D.VENDOR IS '仕入先コード';
COMMENT ON COLUMN C_S102D.VEN_LOC IS '仕入先LOC';
COMMENT ON COLUMN C_S102D.FACTORY_DIV IS '仕入先工区';
COMMENT ON COLUMN C_S102D.RECV IS '受入';
COMMENT ON COLUMN C_S102D.SHIP_LOC IS '出荷場';
COMMENT ON COLUMN C_S102D.ITEM IS '品目';
COMMENT ON COLUMN C_S102D.REVISION IS '版数';
COMMENT ON COLUMN C_S102D.EFFBEG_DATE IS '適用開始日';
COMMENT ON COLUMN C_S102D.EFFEND_DATE IS '適用終了日';
COMMENT ON COLUMN C_S102D.KANBAN_QTY IS '次回設定枚数';
COMMENT ON COLUMN C_S102D.PRODUCT_QTY IS '次回設定数量';
COMMENT ON COLUMN C_S102D.CALC_YYMM IS '設定枚数計算年月';
COMMENT ON COLUMN C_S102D.CALC_REVISION IS '設定枚数計算版数';
COMMENT ON COLUMN C_S102D.MENT_DIV IS 'メンテナンス区分';
COMMENT ON COLUMN C_S102D.LINK_DATE IS 'TOPICS連携日';
COMMENT ON COLUMN C_S102D.USER_ALPHA1 IS 'ユーザ英字１';
COMMENT ON COLUMN C_S102D.USER_ALPHA2 IS 'ユーザ英字２';
COMMENT ON COLUMN C_S102D.USER_ALPHA3 IS 'ユーザ英字３';
COMMENT ON COLUMN C_S102D.USER_NUM1 IS 'ユーザ数字１';
COMMENT ON COLUMN C_S102D.USER_NUM2 IS 'ユーザ数字２';
COMMENT ON COLUMN C_S102D.USER_NUM3 IS 'ユーザ数字３';
COMMENT ON COLUMN C_S102D.USER_DATE IS 'ユーザ日付';
COMMENT ON COLUMN C_S102D.USER_TIME IS 'ユーザ時間';
COMMENT ON COLUMN C_S102D.LOCK_DATE IS 'タイムスタンプ日付';
COMMENT ON COLUMN C_S102D.LOCK_TIME IS 'タイムスタンプ時刻';
COMMENT ON COLUMN C_S102D.INSERT_DTM IS 'データ登録日時';
COMMENT ON COLUMN C_S102D.INSERT_PROGRAM IS 'データ登録元プログラム';
COMMENT ON COLUMN C_S102D.INSERT_ID IS 'データ登録元リソース';
COMMENT ON COLUMN C_S102D.UPDATE_DTM IS 'データ更新日時';
COMMENT ON COLUMN C_S102D.UPDATE_PROGRAM IS 'データ更新元プログラム';
COMMENT ON COLUMN C_S102D.UPDATE_ID IS 'データ更新元リソース';

--以下は「ALTER TABLE～(プライマリーキー追加）」文です。
ALTER TABLE C_S102D
    ADD CONSTRAINT PK_C_S102D PRIMARY KEY (CCN,VENDOR,VEN_LOC,FACTORY_DIV,RECV,SHIP_LOC,ITEM,REVISION,EFFBEG_DATE)
    USING INDEX
    PCTFREE 10
    TABLESPACE DATA1
    STORAGE ( INITIAL 256K NEXT 256K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

