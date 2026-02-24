------------------------------------------------------------------
--  ***** テーブル作成用SQLスクリプト(DLL) *****
-- 【テーブル名】
-- 　　日本語名　　：品目・企業工区コード紐づけマスタ
-- 　　英名（実名）：C_C121D
--                                   2015/10/13(Mon) 16:26:54
------------------------------------------------------------------

--以下は「DROP TABLE～」文です。すでに既存のテーブルがあれば使用。新規のときは無視。
DROP TABLE C_C121D CASCADE CONSTRAINTS
/

--以下は「CREATE TABLE～」文です。
CREATE TABLE C_C121D
(
    CCN                            VARCHAR2(6) DEFAULT ' ' NOT NULL,
    ITEM                           VARCHAR2(30) DEFAULT ' ' NOT NULL,
    REVISION                       VARCHAR2(6) DEFAULT ' ' NOT NULL,
    MAS_LOC                        VARCHAR2(3) DEFAULT ' ' NOT NULL,
    EDI_CMPNY_ORDER                VARCHAR2(10) DEFAULT ' ',
    EDI_OFFC_ORDER                 VARCHAR2(5) DEFAULT ' ',
    EDI_CMPNY_CNTRCT               VARCHAR2(10) DEFAULT ' ',
    EDI_OFFC_CNTRCT                VARCHAR2(5) DEFAULT ' ',
    SHIP_LOC                       VARCHAR2(5) DEFAULT ' ',
    PREVIOUS_AREA1                 VARCHAR2(17) DEFAULT ' ',
    PREVIOUS_AREA2                 VARCHAR2(46) DEFAULT ' ',
    PREVIOUS_AREA3                 VARCHAR2(26) DEFAULT ' ',
    PREVIOUS_AREA4                 VARCHAR2(20) DEFAULT ' ',
    PREVIOUS_AREA5                 VARCHAR2(12) DEFAULT ' ',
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
    UPDATE_ID                      VARCHAR2(20) DEFAULT ' '                -- データ更新元リソース,
    CONSTRAINT PK_C_C121D PRIMARY KEY (CCN, ITEM, REVISION, MAS_LOC) USING INDEX
        PCTFREE 10
        INITRANS 2
        MAXTRANS 255
        TABLESPACE DATA01
        STORAGE(INITIAL 256K MINEXTENTS 1 MAXEXTENTS 2147483645 BUFFER_POOL DEFAULT)
        LOGGING
)
PCTFREE 10
MAXTRANS 255
TABLESPACE DATA01
STORAGE(INITIAL 16K MINEXTENTS 1 MAXEXTENTS 2147483645 BUFFER_POOL DEFAULT)
NOCACHE
LOGGING
/
COMMENT ON TABLE C_C121D IS '品目・企業工区コード紐づけマスタ'
/
COMMENT ON COLUMN C_C121D.CCN IS '会社コード'
/
COMMENT ON COLUMN C_C121D.ITEM IS '品番'
/
COMMENT ON COLUMN C_C121D.REVISION IS '版数'
/
COMMENT ON COLUMN C_C121D.EDI_CMPNY_ORDER IS '発注者企業コード'
/
COMMENT ON COLUMN C_C121D.EDI_OFFC_ORDER IS '発注者工区コード'
/
COMMENT ON COLUMN C_C121D.MAS_LOC IS 'マスタロケーション'
/
COMMENT ON COLUMN C_C121D.EDI_CMPNY_CNTRCT IS '受注者企業コード'
/
COMMENT ON COLUMN C_C121D.EDI_OFFC_CNTRCT IS '受注者工区コード'
/
COMMENT ON COLUMN C_C121D.SHIP_LOC IS '出荷場所'
/
COMMENT ON COLUMN C_C121D.PREVIOUS_AREA1 IS '前工程エリア1'
/
COMMENT ON COLUMN C_C121D.PREVIOUS_AREA2 IS '前工程エリア2'
/
COMMENT ON COLUMN C_C121D.PREVIOUS_AREA3 IS '前工程エリア3'
/
COMMENT ON COLUMN C_C121D.PREVIOUS_AREA4 IS '前工程エリア4'
/
COMMENT ON COLUMN C_C121D.PREVIOUS_AREA5 IS '前工程エリア5'
/
