------------------------------------------------------------------
--  ***** テーブル作成用SQLスクリプト(DLL) *****
-- 【テーブル名】
-- 　　日本語名　　：TOPICS受信ワーク
-- 　　英名（実名）：C_S302D
--                                   2018/04/12(Thu) 18:03:10
------------------------------------------------------------------

/*****************************************************************
-- 以下は「CREATE TABLE～」文(バックアップ作成)です。【実テーブル名_BACK】
CREATE TABLE C_S302D_BACK AS SELECT * FROM C_S302D
;
*****************************************************************/

/*****************************************************************
-- 以下は「DROP TABLE～」文です。
DROP TABLE C_S302D CASCADE CONSTRAINTS
;
*****************************************************************/

--以下は「CREATE TABLE～」文です。
CREATE TABLE C_S302D (
    JOB_NO                          VARCHAR2(10) DEFAULT ' '  NOT NULL ,    -- TOPICS送受信管理NO
    RECORD_SEQ                      NUMBER(4) DEFAULT 0  NOT NULL ,         -- 明細番号
    RECORD_DATA                     VARCHAR2(1022) DEFAULT ' ' ,            -- レコードデータ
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
    STORAGE ( INITIAL 6353K NEXT 636K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

COMMENT ON TABLE C_S302D IS 'TOPICS受信ワーク';

COMMENT ON COLUMN C_S302D.JOB_NO IS 'TOPICS送受信管理NO';
COMMENT ON COLUMN C_S302D.RECORD_SEQ IS '明細番号';
COMMENT ON COLUMN C_S302D.RECORD_DATA IS 'レコードデータ';
COMMENT ON COLUMN C_S302D.USER_ALPHA1 IS 'ユーザ英字１';
COMMENT ON COLUMN C_S302D.USER_ALPHA2 IS 'ユーザ英字２';
COMMENT ON COLUMN C_S302D.USER_ALPHA3 IS 'ユーザ英字３';
COMMENT ON COLUMN C_S302D.USER_NUM1 IS 'ユーザ数字１';
COMMENT ON COLUMN C_S302D.USER_NUM2 IS 'ユーザ数字２';
COMMENT ON COLUMN C_S302D.USER_NUM3 IS 'ユーザ数字３';
COMMENT ON COLUMN C_S302D.USER_DATE IS 'ユーザ日付';
COMMENT ON COLUMN C_S302D.USER_TIME IS 'ユーザ時間';
COMMENT ON COLUMN C_S302D.LOCK_DATE IS 'タイムスタンプ日付';
COMMENT ON COLUMN C_S302D.LOCK_TIME IS 'タイムスタンプ時刻';
COMMENT ON COLUMN C_S302D.INSERT_DTM IS 'データ登録日時';
COMMENT ON COLUMN C_S302D.INSERT_PROGRAM IS 'データ登録元プログラム';
COMMENT ON COLUMN C_S302D.INSERT_ID IS 'データ登録元リソース';
COMMENT ON COLUMN C_S302D.UPDATE_DTM IS 'データ更新日時';
COMMENT ON COLUMN C_S302D.UPDATE_PROGRAM IS 'データ更新元プログラム';
COMMENT ON COLUMN C_S302D.UPDATE_ID IS 'データ更新元リソース';

--以下は「ALTER TABLE～(プライマリーキー追加）」文です。
ALTER TABLE C_S302D
    ADD CONSTRAINT PK_C_S302D PRIMARY KEY (JOB_NO,RECORD_SEQ)
    USING INDEX
    PCTFREE 10
    TABLESPACE DATA1
    STORAGE ( INITIAL 256K NEXT 256K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

