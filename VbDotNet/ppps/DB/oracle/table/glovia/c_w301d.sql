/***********************************************************************
 *                                                                     *
 *  Create Oracle Table and Alternate Key Index(es) for C_W301D.       *
 *                                                                     *
 *  Creation Date: 04/21/14  Time: 15:43:33  Oper: SYS  Term: TY000429 *
 *                                                                     *
 *  System Identifier: PROD  User ID: GLOVIA                           *
 *                                                                     *
 ***********************************************************************
 *                                                                     *
 *              Copyright (c) 2006 GLOVIA International LLC.           *
 *                        All rights reserved.                         *
 ***********************************************************************/
set term off
set feedback off
spool ../usersql/c_w301d.log
/*  Drop primary key for table C_W301D  */
alter table GLOVIA.C_W301D
    drop primary key cascade
;
/*  Drop pk index for table C_W301D  */
drop index PK_C_W301D
;
create table GLOVIA.C_W301D
(
    GL_CCN                         VARCHAR2(2) DEFAULT ' ' NOT NULL,
    VENDOR                         VARCHAR2(10) DEFAULT ' ' NOT NULL,
    GENERATION_TYPE                NUMBER(3,0) DEFAULT 0 NOT NULL,
    EFFECT_FROM_DATE               VARCHAR2(8) DEFAULT ' ' NOT NULL,
    EFFECT_TO_DATE                 VARCHAR2(8) DEFAULT ' ' NOT NULL,
    VENDOR_LONG_NAME               VARCHAR2(64) DEFAULT ' ',
    VENDOR_SHORT_NAME              VARCHAR2(16) DEFAULT ' ',
    NAME_ORDER                     VARCHAR2(12) DEFAULT ' ',
    BILLING                        VARCHAR2(10) DEFAULT ' ',
    PAYEE                          VARCHAR2(10) DEFAULT ' ',
    HOLIDAY_TYPE                   VARCHAR2(5) DEFAULT ' ',
    BUSINESS_DAY_TYPE              VARCHAR2(1) DEFAULT ' ',
    SPOT_PAYMENT                   VARCHAR2(1) DEFAULT ' ',
    ZIP_1                          VARCHAR2(3) DEFAULT ' ',
    ZIP_2                          VARCHAR2(4) DEFAULT ' ',
    ADDRESS_1                      VARCHAR2(64) DEFAULT ' ',
    ADDRESS_2                      VARCHAR2(64) DEFAULT ' ',
    TEL_NO                         VARCHAR2(15) DEFAULT ' ',
    FAX_NO                         VARCHAR2(15) DEFAULT ' ',
    MOBILE_TEL_NO                  VARCHAR2(15) DEFAULT ' ',
    MAIL_ADDR                      VARCHAR2(64) DEFAULT ' ',
    SECTION                        VARCHAR2(64) DEFAULT ' ',
    OWNER                          VARCHAR2(16) DEFAULT ' ',
    SELF_SECTION                   VARCHAR2(64) DEFAULT ' ',
    SELF_OWNER                     VARCHAR2(16) DEFAULT ' ',
    USER_FREE                      VARCHAR2(64) DEFAULT ' ')
      pctfree    5
      pctused    80
      initrans   1
      maxtrans   255
      tablespace DATA01
;
alter table GLOVIA.C_W301D
    modify ( VENDOR_LONG_NAME varchar2(64) default ' ' )
;
/*  Create primary key for table C_W301D  */
alter table GLOVIA.C_W301D
    add constraint PK_C_W301D primary key
           ( GL_CCN,
             VENDOR,
             GENERATION_TYPE,
             EFFECT_FROM_DATE,
             EFFECT_TO_DATE )
             using index
             initrans   2
             maxtrans   255
             tablespace DATA01
             pctfree    10
;
/*  Create table and column comments for table C_W301D  */
comment on table C_W301D is
'    âÔåvéÊà¯êÊéÊçûÉèÅ[ÉN'
;
comment on column C_W301D.GL_CCN is
'[Help=     General Ledger Corporation Control Number ]
[Heading=     GL CCN ]
[Short=     GL CCN ]
[Paging=     GL CCN ]'
;
comment on column C_W301D.VENDOR is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W301D.GENERATION_TYPE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W301D.EFFECT_FROM_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W301D.EFFECT_TO_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W301D.VENDOR_LONG_NAME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W301D.VENDOR_SHORT_NAME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W301D.NAME_ORDER is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W301D.BILLING is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W301D.PAYEE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W301D.HOLIDAY_TYPE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W301D.BUSINESS_DAY_TYPE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W301D.SPOT_PAYMENT is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W301D.ZIP_1 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W301D.ZIP_2 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W301D.ADDRESS_1 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W301D.ADDRESS_2 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W301D.TEL_NO is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W301D.FAX_NO is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W301D.MOBILE_TEL_NO is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W301D.MAIL_ADDR is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W301D.SECTION is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W301D.OWNER is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W301D.SELF_SECTION is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W301D.SELF_OWNER is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W301D.USER_FREE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
spool off
exit
