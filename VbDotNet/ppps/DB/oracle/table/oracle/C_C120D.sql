------------------------------------------------------------------
--  ***** テーブル作成用SQLスクリプト(DLL) *****
-- 【テーブル名】
-- 　　日本語名　　：企業工区コードマスタ
-- 　　英名（実名）：C_C120D
--                                   2015/02/11(Wed) 16:26:54
------------------------------------------------------------------

--以下は「DROP TABLE～」文です。すでに既存のテーブルがあれば使用。新規のときは無視。
DROP TABLE C_C120D CASCADE CONSTRAINTS
/

--以下は「CREATE TABLE～」文です。
CREATE TABLE C_C120D (
    CCN                            VARCHAR2(6) DEFAULT ' ' NOT NULL,
    EDI_COMPANY                    VARCHAR2(10) DEFAULT ' ' NOT NULL,
    EDI_OFFICE                     VARCHAR2(5) DEFAULT ' ' NOT NULL,
    EDI_COMPANY_NAME               VARCHAR2(20) DEFAULT ' ',
    EDI_OFFICE_NAME                VARCHAR2(12) DEFAULT ' ',
    EDI_ISSUE_PROC_DIV             VARCHAR2(2) DEFAULT ' ',
    EDI_BIN_TCKT_FLAG              VARCHAR2(1) DEFAULT ' ',
    CUST_TYPE                      VARCHAR2(2) DEFAULT ' ' NOT NULL,
    SHIP_LOC                       VARCHAR2(5) DEFAULT ' ' NOT NULL,
    SHIP_LOC_NAME                  VARCHAR2(12) DEFAULT ' ',
    SERVER_NO                      VARCHAR2(1) DEFAULT ' ',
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
    CONSTRAINT PK_C_C120D PRIMARY KEY (CCN, EDI_COMPANY, EDI_OFFICE, SHIP_LOC) USING INDEX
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

COMMENT ON TABLE C_C120D IS '    企業工区コードマスタ'
/
COMMENT ON COLUMN C_C120D.CCN IS '会社コード'
/
COMMENT ON COLUMN C_C120D.EDI_COMPANY IS 'EDI企業コード'
/
COMMENT ON COLUMN C_C120D.EDI_OFFICE IS 'EDI工区コード'
/
COMMENT ON COLUMN C_C120D.EDI_COMPANY_NAME IS 'EDI企業名称'
/
COMMENT ON COLUMN C_C120D.EDI_OFFICE_NAME IS 'EDI工区名称'
/
COMMENT ON COLUMN C_C120D.EDI_ISSUE_PROC_DIV IS 'EDI発行工程区分'
/
COMMENT ON COLUMN C_C120D.EDI_BIN_TCKT_FLAG IS 'EDI便チケット'
/
COMMENT ON COLUMN C_C120D.CUST_TYPE IS '取引先区分'
/
COMMENT ON COLUMN C_C120D.SHIP_LOC IS '出荷場所'
/
COMMENT ON COLUMN C_C120D.SHIP_LOC_NAME IS '出荷場所名称'
/
COMMENT ON COLUMN C_C120D.SERVER_NO IS 'サーバ番号'
/
