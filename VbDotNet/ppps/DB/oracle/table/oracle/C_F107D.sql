CREATE TABLE GLOVIA.C_F107D
(
    CCN                            VARCHAR2(6) DEFAULT ' ' NOT NULL,
    ITEM                           VARCHAR2(30) DEFAULT ' ' NOT NULL,
    REVISION                       VARCHAR2(6) DEFAULT ' ' NOT NULL,
    VENDOR                         VARCHAR2(10) DEFAULT ' ' NOT NULL,
    PUR_LOC                        VARCHAR2(6) DEFAULT ' ' NOT NULL,
    EFFBEG_DATE                    DATE NOT NULL,
    IVEN_PQ_QTY                    NUMBER(15,4) DEFAULT 0 NOT NULL,
    EFFEND_DATE                    DATE,
    MKT_UNTPRC_DTL1                NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL2                NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL3                NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL4                NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL5                NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL6                NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL7                NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL8                NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL9                NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL10               NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL11               NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL12               NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL13               NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL14               NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL15               NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL16               NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL17               NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL18               NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL19               NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL20               NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL21               NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL22               NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL23               NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL24               NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL25               NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL26               NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL27               NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL28               NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL29               NUMBER(18,7) DEFAULT 0,
    MKT_UNTPRC_DTL30               NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL1                NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL2                NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL3                NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL4                NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL5                NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL6                NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL7                NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL8                NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL9                NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL10               NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL11               NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL12               NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL13               NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL14               NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL15               NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL16               NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL17               NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL18               NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL19               NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL20               NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL21               NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL22               NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL23               NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL24               NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL25               NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL26               NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL27               NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL28               NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL29               NUMBER(18,7) DEFAULT 0,
    DSC_UNTPRC_DTL30               NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL1                NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL2                NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL3                NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL4                NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL5                NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL6                NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL7                NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL8                NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL9                NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL10               NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL11               NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL12               NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL13               NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL14               NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL15               NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL16               NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL17               NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL18               NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL19               NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL20               NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL21               NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL22               NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL23               NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL24               NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL25               NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL26               NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL27               NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL28               NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL29               NUMBER(18,7) DEFAULT 0,
    SUM_UNTPRC_DTL30               NUMBER(18,7) DEFAULT 0,
    CHANGE_REASON1                 VARCHAR2(8) DEFAULT ' ',
    CHANGE_REASON2                 VARCHAR2(8) DEFAULT ' ',
    CHANGE_REASON3                 VARCHAR2(8) DEFAULT ' ',
    REMARKS                        VARCHAR2(100) DEFAULT ' ',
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
    CONSTRAINT PK_C_F107D PRIMARY KEY (CCN, ITEM, REVISION, VENDOR, PUR_LOC, EFFBEG_DATE, IVEN_PQ_QTY) USING INDEX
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
COMMENT ON TABLE GLOVIA.C_F107D IS '    標準単価明細情報'
/
COMMENT ON COLUMN GLOVIA.C_F107D.CCN IS '会社コード'
/
COMMENT ON COLUMN GLOVIA.C_F107D.ITEM IS '品番'
/
COMMENT ON COLUMN GLOVIA.C_F107D.REVISION IS '版数'
/
COMMENT ON COLUMN GLOVIA.C_F107D.VENDOR IS '仕入先（未使用）'
/
COMMENT ON COLUMN GLOVIA.C_F107D.PUR_LOC IS '調達ロケーション（未使用）'
/
COMMENT ON COLUMN GLOVIA.C_F107D.EFFBEG_DATE IS '有効開始日（未使用）'
/
COMMENT ON COLUMN GLOVIA.C_F107D.IVEN_PQ_QTY IS '数量（未使用）'
/
COMMENT ON COLUMN GLOVIA.C_F107D.EFFEND_DATE IS '有効終了日（未使用）'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL1 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL2 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL3 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL4 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL5 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL6 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL7 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL8 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL9 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL10 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL11 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL12 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL13 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL14 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL15 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL16 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL17 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL18 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL19 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL20 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL21 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL22 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL23 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL24 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL25 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL26 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL27 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL28 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL29 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.MKT_UNTPRC_DTL30 IS '[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL1 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL2 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL3 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL4 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL5 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL6 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL7 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL8 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL9 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL10 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL11 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL12 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL13 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL14 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL15 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL16 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL17 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL18 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL19 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL20 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL21 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL22 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL23 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL24 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL25 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL26 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL27 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL28 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL29 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.DSC_UNTPRC_DTL30 IS '[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL1 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL2 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL3 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL4 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL5 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL6 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL7 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL8 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL9 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL10 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL11 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL12 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL13 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL14 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL15 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL16 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL17 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL18 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL19 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL20 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL21 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL22 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL23 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL24 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL25 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL26 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL27 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL28 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL29 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.SUM_UNTPRC_DTL30 IS '[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.CHANGE_REASON1 IS '[Help=     Change Reason ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.CHANGE_REASON2 IS '[Help=     Change Reason ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.CHANGE_REASON3 IS '[Help=     Change Reason ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.REMARKS IS '[Help=     Remarks ]
[Heading=     Remarks ]
[Short=     Remarks ]
[Paging=     Remarks ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.USER_ALPHA1 IS '[Help=     User Defined Alpha Field 1 ]
[Heading=     USER Alpha 1 ]
[Short=     Alpha 1 ]
[Paging=     Alpha 1 ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.USER_ALPHA2 IS '[Help=     User Defined Alpha Field 2 ]
[Heading=     USER Alpha 2 ]
[Short=     Alpha 2 ]
[Paging=     Alpha 2 ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.USER_ALPHA3 IS '[Help=     User Defined Alpha Field 3 ]
[Heading=     USER Alpha 3 ]
[Short=     Alpha 3 ]
[Paging=     Alpha 3 ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.USER_NUM1 IS '[Help=     User Defined Numeric Field 1 ]
[Heading=     USER Num 1 ]
[Short=     Num 1 ]
[Paging=     Num 1 ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.USER_NUM2 IS '[Help=     User Defined Numeric Field 2 ]
[Heading=     USER Num 2 ]
[Short=     Num 2 ]
[Paging=     Num 2 ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.USER_NUM3 IS '[Help=     User Defined Numeric Field 3 ]
[Heading=     USER Num 3 ]
[Short=     Num 3 ]
[Paging=     Num 3 ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.USER_DATE IS '[Help=     User Defined Date Field ]
[Heading=     USER Date ]
[Short=     USER Date ]
[Paging=     USER Date ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.USER_TIME IS '[Help=     User Defined Time Field ]
[Heading=     USER Time ]
[Short=     Time ]
[Paging=     Time ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.LOCK_DATE IS '[Help=     Date field for Lock Processing ]
[Heading=     Lock Date ]
[Short=     Lock Dte ]
[Paging=     Lock Dte ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.LOCK_TIME IS '[Help=     Time field for Lock Processing ]
[Heading=     Lock Time ]
[Short=     Lock Time ]
[Paging=     Lock Time ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.INSERT_DTM IS '[Help=     Insert Date and Time (Yyyy/MM/dd Hh24:Mi:Ss) ]
[Heading=     Insert Dtm ]
[Short=     Ins Dtm ]
[Paging=     Ins Dtm ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.INSERT_PROGRAM IS '[Help=     Insert Program ]
[Heading=     Insert Program ]
[Short=     Insert Program ]
[Paging=     Insert Program ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.INSERT_ID IS '[Help=     Insert ID ]
[Heading=     Insert ID ]
[Short=     Insert ID ]
[Paging=     Insert ID ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.UPDATE_DTM IS '[Help=     Last update Date and Time (Yyyy/MM/dd Hh24:Mi:Ss) ]
[Heading=     Update Dtm ]
[Short=     Updt Dtm ]
[Paging=     Updt Dtm ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.UPDATE_PROGRAM IS '[Help=     Last update Program ]
[Heading=     Update Program ]
[Short=     Updt Program ]
[Paging=     Updt Program ]'
/
COMMENT ON COLUMN GLOVIA.C_F107D.UPDATE_ID IS '[Help=     Update ID ]
[Heading=     Update ID ]
[Short=     Updt ID ]
[Paging=     Updt ID ]'
/
