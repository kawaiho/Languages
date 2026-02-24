------------------------------------------------------------------
--  ***** テーブル作成用SQLスクリプト(DLL) *****
-- 【テーブル名】
-- 　　日本語名　　：EDI受入履歴
-- 　　英名（実名）：C_C224D
--                                   2015/02/11(Wed) 16:26:54
------------------------------------------------------------------

--以下は「DROP TABLE～」文です。すでに既存のテーブルがあれば使用。新規のときは無視。
DROP TABLE C_C224D CASCADE CONSTRAINTS
/

--以下は「CREATE TABLE～」文です。
CREATE TABLE C_C224D
(
    CCN                            VARCHAR2(6) DEFAULT ' ' NOT NULL,
    FILE_NAME                      VARCHAR2(22) DEFAULT ' ' NOT NULL,
    EDI_DELV_NUM                   VARCHAR2(8) DEFAULT ' ',
    SPLIT_EDI_DELV_NUM             VARCHAR2(8) DEFAULT ' ',
    RES_CODE                       VARCHAR2(5) DEFAULT ' ',
    RECEIPTED_FLAG                 VARCHAR2(1) DEFAULT ' ',
    USER_ALPHA1                    VARCHAR2(10) DEFAULT ' ',
    USER_ALPHA2                    VARCHAR2(20) DEFAULT ' ',
    USER_ALPHA3                    VARCHAR2(30) DEFAULT ' ',
    USER_NUM1                      NUMBER(11,4) DEFAULT 0,
    USER_NUM2                      NUMBER(13,4) DEFAULT 0,
    USER_NUM3                      NUMBER(15,4) DEFAULT 0,
    USER_DATE                      DATE,
    USER_TIME                      VARCHAR2(6) DEFAULT ' ',
    LOCK_DATE                      DATE,
    LOCK_TIME                      VARCHAR2(6) DEFAULT ' ',
    INSERT_DTM                     VARCHAR2(19) DEFAULT ' ',
    INSERT_PROGRAM                 VARCHAR2(30) DEFAULT ' ',
    INSERT_ID                      VARCHAR2(20) DEFAULT ' ',
    UPDATE_DTM                     VARCHAR2(19) DEFAULT ' ',
    UPDATE_PROGRAM                 VARCHAR2(30) DEFAULT ' ',
    UPDATE_ID                      VARCHAR2(20) DEFAULT ' ',
    CONSTRAINT PK_C_C224D PRIMARY KEY (CCN, FILE_NAME) USING INDEX
        PCTFREE 10
        INITRANS 2
        MAXTRANS 255
        TABLESPACE DATA01
        STORAGE(INITIAL 64K MINEXTENTS 1 MAXEXTENTS 2147483645 BUFFER_POOL DEFAULT)
        LOGGING
)
PCTFREE 5
MAXTRANS 255
TABLESPACE DATA01
STORAGE(INITIAL 64K MINEXTENTS 1 MAXEXTENTS 2147483645 BUFFER_POOL DEFAULT)
NOCACHE
LOGGING
/
COMMENT ON TABLE C_C224D IS '    EDI受入履歴'
/
COMMENT ON COLUMN C_C224D.CCN IS '会社コード'
/
COMMENT ON COLUMN C_C224D.FILE_NAME IS 'ファイル名'
/
COMMENT ON COLUMN C_C224D.EDI_DELV_NUM IS 'EDI納品書番号'
/
COMMENT ON COLUMN C_C224D.SPLIT_EDI_DELV_NUM IS '連携用EDI納品書番号'
/
COMMENT ON COLUMN C_C224D.RES_CODE IS '処理結果'
/
COMMENT ON COLUMN C_C224D.RECEIPTED_FLAG IS '完納フラグ'
/
