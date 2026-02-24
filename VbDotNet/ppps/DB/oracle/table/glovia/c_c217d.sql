/***********************************************************************
 *                                                                     *
 *  Create Oracle Table and Alternate Key Index(es) for C_C217D.       *
 *                                                                     *
 *  Creation Date: 04/02/14  Time: 10:01:24  Oper: SYS  Term: TY000052 *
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
spool ../usersql/c_c217d.log
/*  Drop primary key for table C_C217D  */
alter table GLOVIA.C_C217D
    drop primary key cascade
;
create table GLOVIA.C_C217D
    ( PUR_CCN              varchar2(6)     default ' ' not null,
      PO_NUM               varchar2(20)    default ' ' not null,
      PO_LINE              varchar2(4)     default ' ' not null,
      VEN_ITEM             varchar2(30)    default ' ',
      VEN_REVISION         varchar2(6)     default ' ',
      VEN_ITEM_DESCRIPTION varchar2(50)    default ' ',
      PRJ_CODE             varchar2(20)    default ' ',
      RQT_NO               varchar2(20)    default ' ',
      BRANCH_NO            varchar2(6)     default ' ',
      AGC                  varchar2(4)     default ' ',
      ORDER_RQT_UM         varchar2(2)     default ' ',
      MAKER                varchar2(20)    default ' ',
      REMARKS              varchar2(20)    default ' ',
      USER_ALPHA1          varchar2(10)    default ' ',
      USER_ALPHA2          varchar2(20)    default ' ',
      USER_ALPHA3          varchar2(30)    default ' ',
      USER_NUM1            number(11,4)    default 0,
      USER_NUM2            number(13,4)    default 0,
      USER_NUM3            number(15,4)    default 0,
      USER_DATE            date,
      USER_TIME            varchar2(6)     default ' ',
      LOCK_DATE            date,
      LOCK_TIME            varchar2(6)     default ' ',
      INSERT_DTM           varchar2(19)    default ' ',
      INSERT_PROGRAM       varchar2(30)    default ' ',
      INSERT_ID            varchar2(20)    default ' ',
      UPDATE_DTM           varchar2(19)    default ' ',
      UPDATE_PROGRAM       varchar2(30)    default ' ',
      UPDATE_ID            varchar2(20)    default ' ' )
      pctfree    5
      pctused    80
      initrans   1
      maxtrans   255
      tablespace DATA01
;
/*  Create primary key for table C_C217D  */
alter table GLOVIA.C_C217D
    add constraint PK_C_C217D primary key
           ( PUR_CCN,
             PO_NUM,
             PO_LINE )
             using index
             initrans   2
             maxtrans   255
             tablespace INDEX01
             pctfree    10
;
/*  Create table and column comments for table C_C217D  */
comment on table C_C217D is
'    äOïtPOîÒç›å…ïi'
;
comment on column C_C217D.PUR_CCN is
'[Help=     Purchasing Corporation Control Number for Company ]
[Heading=     Pur CCN ]
[Short=     Pur CCN ]
[Paging=     Pur CCN ]'
;
comment on column C_C217D.PO_NUM is
'[Help=     Purchase Order Number ]
[Heading=     Purchase Order ]
[Short=     PO ]
[Paging=     PO ]'
;
comment on column C_C217D.PO_LINE is
'[Help=     Purchase Order Line Number ]
[Heading=     Line ]
[Short=     Line ]
[Paging=     Line ]'
;
comment on column C_C217D.VEN_ITEM is
'[Help=     Vendor Item ]
[Heading=     Vendor Item ]
[Short=     Ven Item ]
[Paging=     Ven Item ]'
;
comment on column C_C217D.VEN_REVISION is
'[Help=     Vendor Item Revision ]
[Heading=     Vendor Revision ]
[Short=     Revision ]
[Paging=     Revision ]'
;
comment on column C_C217D.VEN_ITEM_DESCRIPTION is
'[Help=     Vendor Item Description ]
[Heading=     Vendor Item Description ]
[Short=     Ven Itm Desc ]
[Paging=     Ven Itm Desc ]'
;
comment on column C_C217D.PRJ_CODE is
'[Help=     Project Code ]
[Heading=     Project Code ]
[Short=     PROJECT CD ]
[Paging=     PROJECT CD ]'
;
comment on column C_C217D.RQT_NO is
'[Help=     Request No. ]
[Heading=     Request No. ]
[Short=     REQUEST NO ]
[Paging=     REQUEST NO ]'
;
comment on column C_C217D.BRANCH_NO is
'[Help=     Branch No. ]
[Heading=     Branch No. ]
[Short=     BRANCH NO ]
[Paging=     BRANCH NO ]'
;
comment on column C_C217D.AGC is
'[Help=     Accounting Group Code (AGC) ]
[Heading=     AGC ]
[Short=     AGC ]
[Paging=     AGC ]'
;
comment on column C_C217D.ORDER_RQT_UM is
'[Help=     Order Request UM ]
[Heading=     Order Request UM ]
[Short=     ORDER REQUEST UM ]
[Paging=     ORDER REQUEST UM ]'
;
comment on column C_C217D.MAKER is
'[Help=     Maker ]
[Heading=     Maker ]
[Short=     MAKER ]
[Paging=     MAKER ]'
;
comment on column C_C217D.REMARKS is
'[Help=     Remarks ]
[Heading=     Remarks ]
[Short=     Remarks ]
[Paging=     Remarks ]'
;
comment on column C_C217D.USER_ALPHA1 is
'[Help=     User Defined Alpha Field 1 ]
[Heading=     USER Alpha 1 ]
[Short=     Alpha 1 ]
[Paging=     Alpha 1 ]'
;
comment on column C_C217D.USER_ALPHA2 is
'[Help=     User Defined Alpha Field 2 ]
[Heading=     USER Alpha 2 ]
[Short=     Alpha 2 ]
[Paging=     Alpha 2 ]'
;
comment on column C_C217D.USER_ALPHA3 is
'[Help=     User Defined Alpha Field 3 ]
[Heading=     USER Alpha 3 ]
[Short=     Alpha 3 ]
[Paging=     Alpha 3 ]'
;
comment on column C_C217D.USER_NUM1 is
'[Help=     User Defined Numeric Field 1 ]
[Heading=     USER Num 1 ]
[Short=     Num 1 ]
[Paging=     Num 1 ]'
;
comment on column C_C217D.USER_NUM2 is
'[Help=     User Defined Numeric Field 2 ]
[Heading=     USER Num 2 ]
[Short=     Num 2 ]
[Paging=     Num 2 ]'
;
comment on column C_C217D.USER_NUM3 is
'[Help=     User Defined Numeric Field 3 ]
[Heading=     USER Num 3 ]
[Short=     Num 3 ]
[Paging=     Num 3 ]'
;
comment on column C_C217D.USER_DATE is
'[Help=     User Defined Date Field ]
[Heading=     USER Date ]
[Short=     USER Date ]
[Paging=     USER Date ]'
;
comment on column C_C217D.USER_TIME is
'[Help=     User Defined Time Field ]
[Heading=     USER Time ]
[Short=     Time ]
[Paging=     Time ]'
;
comment on column C_C217D.LOCK_DATE is
'[Help=     Date field for Lock Processing ]
[Heading=     Lock Date ]
[Short=     Lock Dte ]
[Paging=     Lock Dte ]'
;
comment on column C_C217D.LOCK_TIME is
'[Help=     Time field for Lock Processing ]
[Heading=     Lock Time ]
[Short=     Lock Time ]
[Paging=     Lock Time ]'
;
comment on column C_C217D.INSERT_DTM is
'[Help=     Insert Date and Time (Yyyy/MM/dd Hh24:Mi:Ss) ]
[Heading=     Insert Dtm ]
[Short=     Ins Dtm ]
[Paging=     Ins Dtm ]'
;
comment on column C_C217D.INSERT_PROGRAM is
'[Help=     Insert Program ]
[Heading=     Insert Program ]
[Short=     Insert Program ]
[Paging=     Insert Program ]'
;
comment on column C_C217D.INSERT_ID is
'[Help=     Insert ID ]
[Heading=     Insert ID ]
[Short=     Insert ID ]
[Paging=     Insert ID ]'
;
comment on column C_C217D.UPDATE_DTM is
'[Help=     Last update Date and Time (Yyyy/MM/dd Hh24:Mi:Ss) ]
[Heading=     Update Dtm ]
[Short=     Updt Dtm ]
[Paging=     Updt Dtm ]'
;
comment on column C_C217D.UPDATE_PROGRAM is
'[Help=     Last update Program ]
[Heading=     Update Program ]
[Short=     Updt Program ]
[Paging=     Updt Program ]'
;
comment on column C_C217D.UPDATE_ID is
'[Help=     Update ID ]
[Heading=     Update ID ]
[Short=     Updt ID ]
[Paging=     Updt ID ]'
;
spool off
exit
