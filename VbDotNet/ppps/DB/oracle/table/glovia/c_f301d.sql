/***********************************************************************
 *                                                                     *
 *  Create Oracle Table and Alternate Key Index(es) for C_F301D.       *
 *                                                                     *
 *  Creation Date: 06/17/14  Time: 09:57:24  Oper: SYS  Term: TY001260 *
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
spool ../usersql/c_f301d.log
/*  Drop primary key for table C_F301D  */
alter table GLOVIA.C_F301D
    drop primary key cascade
;
/*  Drop pk index for table C_F301D  */
drop index PK_C_F301D
;
create table GLOVIA.C_F301D
    ( PROCESS_ID         varchar2(8)     default ' ' not null,
      SEQ                varchar2(4)     default ' ' not null,
      CCN                varchar2(6)     default ' ' not null,
      ITEM               varchar2(30)    default ' ' not null,
      REVISION           varchar2(6)     default ' ' not null,
      ITEM_DESC          varchar2(50)    default ' ',
      LVL                number(5,0)     default 0,
      REQUIRED_QTY       number(15,4)    default 0,
      UM                 varchar2(2)     default ' ',
      TARGET_UNIT_PRICE  number(15,4)    default 0,
      ACT_BUY_UNIT_PRICE number(15,4)    default 0,
      TARGET_AMT         number(14,3)    default 0,
      ACT_BUY_AMT        number(14,3)    default 0,
      AMT_DIFF           number(14,3)    default 0,
      USER_ALPHA1        varchar2(10)    default ' ',
      USER_ALPHA2        varchar2(20)    default ' ',
      USER_ALPHA3        varchar2(30)    default ' ',
      USER_NUM1          number(11,4)    default 0,
      USER_NUM2          number(13,4)    default 0,
      USER_NUM3          number(15,4)    default 0,
      USER_DATE          date,
      USER_TIME          varchar2(6)     default ' ' )
      pctfree    5
      pctused    80
      initrans   1
      maxtrans   255
      tablespace DATA01
;
/*  Create primary key for table C_F301D  */
alter table GLOVIA.C_F301D
    add constraint PK_C_F301D primary key
           ( PROCESS_ID,
             SEQ,
             CCN,
             ITEM,
             REVISION )
             using index
             initrans   2
             maxtrans   255
             tablespace INDEX01
             pctfree    10
;
/*  Create table and column comments for table C_F301D  */
comment on table C_F301D is
'    é¿ê—å¥âøè∆âÔÉèÅ[ÉN'
;
comment on column C_F301D.PROCESS_ID is
'[Help=     Process ID ]
[Heading=     Process ID ]
[Short=     Proc ID ]
[Paging=     Proc ID ]'
;
comment on column C_F301D.SEQ is
'[Help=     Sequence No. ]
[Heading=     Sequence No. ]
[Short=     Sequence No. ]
[Paging=     Sequence No. ]'
;
comment on column C_F301D.CCN is
'[Help=     Company ]
[Heading=     CCN ]
[Short=     CCN ]
[Paging=     CCN ]'
;
comment on column C_F301D.ITEM is
'[Help=     Item Identification ]
[Heading=     Item ]
[Short=     Item ]
[Paging=     Item ]'
;
comment on column C_F301D.REVISION is
'[Help=     Item Revision Identification ]
[Heading=     Revision ]
[Short=     Rev ]
[Paging=     Rev ]'
;
comment on column C_F301D.ITEM_DESC is
'[Help=     Item Description ]
[Heading=     Item Description ]
[Short=     Item Description ]
[Paging=     Item Description ]'
;
comment on column C_F301D.LVL is
'[Help=     Level ]
[Heading=     Level ]
[Short=     Level ]
[Paging=     Level ]'
;
comment on column C_F301D.REQUIRED_QTY is
'[Help=     Required Quantity ]
[Heading=     Required Quantity ]
[Short=     Required Quantity ]
[Paging=     Required Quantity ]'
;
comment on column C_F301D.UM is
'[Help=     Unit Measure ]
[Heading=     Unit Measure ]
[Short=     UNIT MEAS ]
[Paging=     UNIT MEAS ]'
;
comment on column C_F301D.TARGET_UNIT_PRICE is
'[Help=     Comparing Target Unit Price ]
[Heading=     Target Unit Price ]
[Short=     TGT UNIT PRC ]
[Paging=     TGT UNIT PRC ]'
;
comment on column C_F301D.ACT_BUY_UNIT_PRICE is
'[Help=     Actual Buy Unit Price ]
[Heading=     Actual Buy Unit Price ]
[Short=     ACT BUY UNIT PRC ]
[Paging=     ACT BUY UNIT PRC ]'
;
comment on column C_F301D.TARGET_AMT is
'[Help=     Comparing Target Amount ]
[Heading=     Target Amount ]
[Short=     TGT AMT ]
[Paging=     TGT AMT ]'
;
comment on column C_F301D.ACT_BUY_AMT is
'[Help=     Actual Buy Amount ]
[Heading=     Actual Buy Amount ]
[Short=     ACT BUY AMT ]
[Paging=     ACT BUY AMT ]'
;
comment on column C_F301D.AMT_DIFF is
'[Help=     Amount Difference ]
[Heading=     Amount Difference ]
[Short=     Amt Difference ]
[Paging=     Amt Difference ]'
;
comment on column C_F301D.USER_ALPHA1 is
'[Help=     User Defined Alpha Field 1 ]
[Heading=     USER Alpha 1 ]
[Short=     Alpha 1 ]
[Paging=     Alpha 1 ]'
;
comment on column C_F301D.USER_ALPHA2 is
'[Help=     User Defined Alpha Field 2 ]
[Heading=     USER Alpha 2 ]
[Short=     Alpha 2 ]
[Paging=     Alpha 2 ]'
;
comment on column C_F301D.USER_ALPHA3 is
'[Help=     User Defined Alpha Field 3 ]
[Heading=     USER Alpha 3 ]
[Short=     Alpha 3 ]
[Paging=     Alpha 3 ]'
;
comment on column C_F301D.USER_NUM1 is
'[Help=     User Defined Numeric Field 1 ]
[Heading=     USER Num 1 ]
[Short=     Num 1 ]
[Paging=     Num 1 ]'
;
comment on column C_F301D.USER_NUM2 is
'[Help=     User Defined Numeric Field 2 ]
[Heading=     USER Num 2 ]
[Short=     Num 2 ]
[Paging=     Num 2 ]'
;
comment on column C_F301D.USER_NUM3 is
'[Help=     User Defined Numeric Field 3 ]
[Heading=     USER Num 3 ]
[Short=     Num 3 ]
[Paging=     Num 3 ]'
;
comment on column C_F301D.USER_DATE is
'[Help=     User Defined Date Field ]
[Heading=     USER Date ]
[Short=     USER Date ]
[Paging=     USER Date ]'
;
comment on column C_F301D.USER_TIME is
'[Help=     User Defined Time Field ]
[Heading=     USER Time ]
[Short=     Time ]
[Paging=     Time ]'
;
spool off
exit
