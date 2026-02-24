/***********************************************************************
 *                                                                     *
 *  Create Oracle Table and Alternate Key Index(es) for C_C219D.       *
 *                                                                     *
 *  Creation Date: 04/02/14  Time: 10:01:47  Oper: SYS  Term: TY000052 *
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
spool ../usersql/c_c219d.log
/*  Drop primary key for table C_C219D  */
alter table GLOVIA.C_C219D
    drop primary key cascade
;
create table GLOVIA.C_C219D
    ( CCN            varchar2(6)     default ' ' not null,
      DELV_YYMM      varchar2(6)     default ' ' not null,
      VENDOR         varchar2(10)    default ' ' not null,
      ITEM           varchar2(30)    default ' ' not null,
      REVISION       varchar2(6)     default ' ' not null,
      RESERVE_DATE   date,
      RESV_QTY       number(15,4)    default 0,
      SPOT_QTY       number(15,4)    default 0,
      LEAV_RESV_QTY  number(15,4)    default 0,
      USER_ALPHA1    varchar2(10)    default ' ',
      USER_ALPHA2    varchar2(20)    default ' ',
      USER_ALPHA3    varchar2(30)    default ' ',
      USER_NUM1      number(11,4)    default 0,
      USER_NUM2      number(13,4)    default 0,
      USER_NUM3      number(15,4)    default 0,
      USER_DATE      date,
      USER_TIME      varchar2(6)     default ' ',
      LOCK_DATE      date,
      LOCK_TIME      varchar2(6)     default ' ',
      INSERT_DTM     varchar2(19)    default ' ',
      INSERT_PROGRAM varchar2(30)    default ' ',
      INSERT_ID      varchar2(20)    default ' ',
      UPDATE_DTM     varchar2(19)    default ' ',
      UPDATE_PROGRAM varchar2(30)    default ' ',
      UPDATE_ID      varchar2(20)    default ' ' )
      pctfree    5
      pctused    80
      initrans   1
      maxtrans   255
      tablespace DATA01
;
/*  Create primary key for table C_C219D  */
alter table GLOVIA.C_C219D
    add constraint PK_C_C219D primary key
           ( CCN,
             DELV_YYMM,
             VENDOR,
             ITEM,
             REVISION )
             using index
             initrans   2
             maxtrans   255
             tablespace INDEX01
             pctfree    10
;
/*  Create table and column comments for table C_C219D  */
comment on table C_C219D is
'    ñ≥èûéxããïió\ñÒèÓïÒ'
;
comment on column C_C219D.CCN is
'[Help=     Company ]
[Heading=     CCN ]
[Short=     CCN ]
[Paging=     CCN ]'
;
comment on column C_C219D.DELV_YYMM is
'[Help=     Delivery Year Month ]
[Heading=     Delivery Year Month ]
[Short=     DELIV YR MO ]
[Paging=     DELIV YR MO ]'
;
comment on column C_C219D.VENDOR is
'[Help=     Supplier Identification ]
[Heading=     Vendor ]
[Short=     Vendor ]
[Paging=     Vendor ]'
;
comment on column C_C219D.ITEM is
'[Help=     Item Identification ]
[Heading=     Item ]
[Short=     Item ]
[Paging=     Item ]'
;
comment on column C_C219D.REVISION is
'[Help=     Item Revision Identification ]
[Heading=     Revision ]
[Short=     Rev ]
[Paging=     Rev ]'
;
comment on column C_C219D.RESERVE_DATE is
'[Help=     Reserving Date ]
[Heading=     Reserve Date ]
[Short=     RESERVE DTE ]
[Paging=     RESERVE DTE ]'
;
comment on column C_C219D.RESV_QTY is
'[Help=     Reserving Quantity ]
[Heading=     Reserve Qty ]
[Short=      ]
[Paging=      ]'
;
comment on column C_C219D.SPOT_QTY is
'[Help=     Spot Quantity ]
[Heading=     Spot Qty ]
[Short=     SPOT QTY ]
[Paging=     SPOT QTY ]'
;
comment on column C_C219D.LEAV_RESV_QTY is
'[Help=     Leave Reserving Quantity ]
[Heading=     Leave Reserve Qty ]
[Short=     LEAVE RESERVE QTY ]
[Paging=     LEAVE RESERVE QTY ]'
;
comment on column C_C219D.USER_ALPHA1 is
'[Help=     User Defined Alpha Field 1 ]
[Heading=     USER Alpha 1 ]
[Short=     Alpha 1 ]
[Paging=     Alpha 1 ]'
;
comment on column C_C219D.USER_ALPHA2 is
'[Help=     User Defined Alpha Field 2 ]
[Heading=     USER Alpha 2 ]
[Short=     Alpha 2 ]
[Paging=     Alpha 2 ]'
;
comment on column C_C219D.USER_ALPHA3 is
'[Help=     User Defined Alpha Field 3 ]
[Heading=     USER Alpha 3 ]
[Short=     Alpha 3 ]
[Paging=     Alpha 3 ]'
;
comment on column C_C219D.USER_NUM1 is
'[Help=     User Defined Numeric Field 1 ]
[Heading=     USER Num 1 ]
[Short=     Num 1 ]
[Paging=     Num 1 ]'
;
comment on column C_C219D.USER_NUM2 is
'[Help=     User Defined Numeric Field 2 ]
[Heading=     USER Num 2 ]
[Short=     Num 2 ]
[Paging=     Num 2 ]'
;
comment on column C_C219D.USER_NUM3 is
'[Help=     User Defined Numeric Field 3 ]
[Heading=     USER Num 3 ]
[Short=     Num 3 ]
[Paging=     Num 3 ]'
;
comment on column C_C219D.USER_DATE is
'[Help=     User Defined Date Field ]
[Heading=     USER Date ]
[Short=     USER Date ]
[Paging=     USER Date ]'
;
comment on column C_C219D.USER_TIME is
'[Help=     User Defined Time Field ]
[Heading=     USER Time ]
[Short=     Time ]
[Paging=     Time ]'
;
comment on column C_C219D.LOCK_DATE is
'[Help=     Date field for Lock Processing ]
[Heading=     Lock Date ]
[Short=     Lock Dte ]
[Paging=     Lock Dte ]'
;
comment on column C_C219D.LOCK_TIME is
'[Help=     Time field for Lock Processing ]
[Heading=     Lock Time ]
[Short=     Lock Time ]
[Paging=     Lock Time ]'
;
comment on column C_C219D.INSERT_DTM is
'[Help=     Insert Date and Time (Yyyy/MM/dd Hh24:Mi:Ss) ]
[Heading=     Insert Dtm ]
[Short=     Ins Dtm ]
[Paging=     Ins Dtm ]'
;
comment on column C_C219D.INSERT_PROGRAM is
'[Help=     Insert Program ]
[Heading=     Insert Program ]
[Short=     Insert Program ]
[Paging=     Insert Program ]'
;
comment on column C_C219D.INSERT_ID is
'[Help=     Insert ID ]
[Heading=     Insert ID ]
[Short=     Insert ID ]
[Paging=     Insert ID ]'
;
comment on column C_C219D.UPDATE_DTM is
'[Help=     Last update Date and Time (Yyyy/MM/dd Hh24:Mi:Ss) ]
[Heading=     Update Dtm ]
[Short=     Updt Dtm ]
[Paging=     Updt Dtm ]'
;
comment on column C_C219D.UPDATE_PROGRAM is
'[Help=     Last update Program ]
[Heading=     Update Program ]
[Short=     Updt Program ]
[Paging=     Updt Program ]'
;
comment on column C_C219D.UPDATE_ID is
'[Help=     Update ID ]
[Heading=     Update ID ]
[Short=     Updt ID ]
[Paging=     Updt ID ]'
;
spool off
exit
