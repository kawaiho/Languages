------------------------------------------------------------------
--  ***** テーブル作成用SQLスクリプト(DLL) *****
-- 【テーブル名】
-- 　　日本語名　　：EDI納入指示情報
-- 　　英名（実名）：C_C223D
--                                   2015/02/11(Wed) 16:26:54
------------------------------------------------------------------

--以下は「DROP TABLE～」文です。すでに既存のテーブルがあれば使用。新規のときは無視。
DROP TABLE C_C223D CASCADE CONSTRAINTS
/

--以下は「CREATE TABLE～」文です。
CREATE TABLE C_C223D
(
    CCN                            VARCHAR2(6) DEFAULT ' ' NOT NULL,
    EDI_DELV_NUM                   VARCHAR2(8) DEFAULT ' ' NOT NULL,
    EDI_DELV_LINE                  VARCHAR2(4) DEFAULT ' ' NOT NULL,
    EDI_DELV_REQ_NUM               VARCHAR2(17) DEFAULT ' ',
    EDI_MOD_INFO_ID                VARCHAR2(1) DEFAULT ' ',
    EDI_DELV_NUM_OLD               VARCHAR2(8) DEFAULT ' ',
    EDI_DELV_LINE_OLD              VARCHAR2(4) DEFAULT ' ',
    PO_NUM                         VARCHAR2(20) DEFAULT ' ',
    PO_LINE                        VARCHAR2(4) DEFAULT ' ',
    PO_DEL_NUM                     VARCHAR2(3) DEFAULT ' ',
    DELV_NUM                       VARCHAR2(3) DEFAULT ' ',
    REQD_DATE                      DATE,
    EDI_CMPNY_ORDER                VARCHAR2(10) DEFAULT ' ',
    EDI_OFFC_ORDER                 VARCHAR2(5) DEFAULT ' ',
    EDI_CMPNY_CNTRCT               VARCHAR2(10) DEFAULT ' ',
    EDI_OFFC_CNTRCT                VARCHAR2(5) DEFAULT ' ',
    EDI_CMPNY_OWNR                 VARCHAR2(10) DEFAULT ' ',
    EDI_OFFC_OWNR                  VARCHAR2(5) DEFAULT ' ',
    EDI_CMPNY_DELV                 VARCHAR2(10) DEFAULT ' ',
    EDI_OFFC_DELV                  VARCHAR2(5) DEFAULT ' ',
    EDI_DELV_LOC                   VARCHAR2(5) DEFAULT ' ',
    EDI_CMPNY_SHIP                 VARCHAR2(10) DEFAULT ' ',
    EDI_OFFC_SHIP                  VARCHAR2(5) DEFAULT ' ',
    EDI_SHIP_LOC                   VARCHAR2(5) DEFAULT ' ',
    EDI_ITEM                       VARCHAR2(25) DEFAULT ' ',
    EDI_ITEM_ID                    VARCHAR2(25) DEFAULT ' ',
    PRINT_REV                      NUMBER(3,0) DEFAULT 0,
    ISSUE_DATE                     DATE,
    PROC_DATE                      DATE,
    PROC_TIME                      VARCHAR2(6) DEFAULT ' ',
    PROC_ID                        VARCHAR2(20) DEFAULT ' ',
    RES_CODE                       VARCHAR2(5) DEFAULT ' ',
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
    UPDATE_ID                      VARCHAR2(20) DEFAULT ' '
)
PCTFREE 5
MAXTRANS 255
TABLESPACE DATA01
STORAGE(INITIAL 64K MINEXTENTS 1 MAXEXTENTS 2147483645 BUFFER_POOL DEFAULT)
NOCACHE
LOGGING
/
COMMENT ON TABLE C_C223D IS '    Edi納入指示情報'
/
COMMENT ON COLUMN C_C223D.CCN IS '会社コード'
/
COMMENT ON COLUMN C_C223D.EDI_DELV_NUM IS 'EDI納品書番号'
/
COMMENT ON COLUMN C_C223D.EDI_DELV_LINE IS 'EDI納品書明細番号'
/
COMMENT ON COLUMN C_C223D.EDI_DELV_REQ_NUM IS 'EDI納入指示番号'
/
COMMENT ON COLUMN C_C223D.EDI_MOD_INFO_ID IS '変更情報提供識別'
/
COMMENT ON COLUMN C_C223D.EDI_DELV_NUM_OLD IS 'EDI納品書番号(変更前)'
/
COMMENT ON COLUMN C_C223D.EDI_DELV_LINE_OLD IS 'EDI納品書明細番号(変更前)'
/
COMMENT ON COLUMN C_C223D.PO_NUM IS '購買オーダ'
/
COMMENT ON COLUMN C_C223D.PO_LINE IS '購買ライン'
/
COMMENT ON COLUMN C_C223D.PO_DEL_NUM IS '納入ライン'
/
COMMENT ON COLUMN C_C223D.DELV_NUM IS '納入便'
/
COMMENT ON COLUMN C_C223D.REQD_DATE IS '納入指示日'
/
COMMENT ON COLUMN C_C223D.EDI_CMPNY_ORDER IS '発注者（企業コード）'
/
COMMENT ON COLUMN C_C223D.EDI_OFFC_ORDER IS '発注者（工区コード）'
/
COMMENT ON COLUMN C_C223D.EDI_CMPNY_CNTRCT IS '受注者（企業コード）'
/
COMMENT ON COLUMN C_C223D.EDI_OFFC_CNTRCT IS '受注者（工区コード）'
/
COMMENT ON COLUMN C_C223D.EDI_CMPNY_OWNR IS '発注元（企業コード）'
/
COMMENT ON COLUMN C_C223D.EDI_OFFC_OWNR IS '発注元（工区コード）'
/
COMMENT ON COLUMN C_C223D.EDI_CMPNY_DELV IS '納入先（企業コード）'
/
COMMENT ON COLUMN C_C223D.EDI_OFFC_DELV IS '納入先（工区コード）'
/
COMMENT ON COLUMN C_C223D.EDI_DELV_LOC IS '納入場所'
/
COMMENT ON COLUMN C_C223D.EDI_CMPNY_SHIP IS '出荷元（企業コード）'
/
COMMENT ON COLUMN C_C223D.EDI_OFFC_SHIP IS '出荷元(工区コード)'
/
COMMENT ON COLUMN C_C223D.EDI_SHIP_LOC IS '出荷場所'
/
COMMENT ON COLUMN C_C223D.EDI_ITEM IS '部品番号'
/
COMMENT ON COLUMN C_C223D.EDI_ITEM_ID IS '部品取扱識別'
/
COMMENT ON COLUMN C_C223D.PRINT_REV IS '印刷枝番'
/
COMMENT ON COLUMN C_C223D.ISSUE_DATE IS '発行日'
/
COMMENT ON COLUMN C_C223D.PROC_DATE IS '処理日'
/
COMMENT ON COLUMN C_C223D.PROC_TIME IS '処理時刻'
/
COMMENT ON COLUMN C_C223D.PROC_ID IS '処理番号'
/
COMMENT ON COLUMN C_C223D.RES_CODE IS '処理結果'
/
