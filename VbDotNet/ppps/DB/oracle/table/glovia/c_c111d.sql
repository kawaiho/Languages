/***********************************************************************
 *                                                                     *
 *  Create Oracle Table and Alternate Key Index(es) for C_C111D.       *
 *                                                                     *
 *  Creation Date: 04/02/14  Time: 10:00:27  Oper: SYS  Term: TY000052 *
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
spool ../usersql/c_c111d.log
/*  Drop primary key for table C_C111D  */
alter table GLOVIA.C_C111D
    drop primary key cascade
;
create table GLOVIA.C_C111D
    ( CCN              varchar2(6)     default ' ' not null,
      ITEM             varchar2(30)    default ' ' not null,
      REVISION         varchar2(6)     default ' ' not null,
      VENDOR           varchar2(10)    default ' ' not null,
      PUR_LOC          varchar2(6)     default ' ' not null,
      EFFBEG_DATE      date                        not null,
      IVEN_PQ_QTY      number(15,4)    default 0 not null,
      EFFEND_DATE      date,
      MKT_UNTPRC_DTL1  number(15,4)    default 0,
      MKT_UNTPRC_DTL2  number(15,4)    default 0,
      MKT_UNTPRC_DTL3  number(15,4)    default 0,
      MKT_UNTPRC_DTL4  number(15,4)    default 0,
      MKT_UNTPRC_DTL5  number(15,4)    default 0,
      MKT_UNTPRC_DTL6  number(15,4)    default 0,
      MKT_UNTPRC_DTL7  number(15,4)    default 0,
      MKT_UNTPRC_DTL8  number(15,4)    default 0,
      MKT_UNTPRC_DTL9  number(15,4)    default 0,
      MKT_UNTPRC_DTL10 number(15,4)    default 0,
      MKT_UNTPRC_DTL11 number(15,4)    default 0,
      MKT_UNTPRC_DTL12 number(15,4)    default 0,
      MKT_UNTPRC_DTL13 number(15,4)    default 0,
      MKT_UNTPRC_DTL14 number(15,4)    default 0,
      MKT_UNTPRC_DTL15 number(15,4)    default 0,
      MKT_UNTPRC_DTL16 number(15,4)    default 0,
      MKT_UNTPRC_DTL17 number(15,4)    default 0,
      MKT_UNTPRC_DTL18 number(15,4)    default 0,
      MKT_UNTPRC_DTL19 number(15,4)    default 0,
      MKT_UNTPRC_DTL20 number(15,4)    default 0,
      MKT_UNTPRC_DTL21 number(15,4)    default 0,
      MKT_UNTPRC_DTL22 number(15,4)    default 0,
      MKT_UNTPRC_DTL23 number(15,4)    default 0,
      MKT_UNTPRC_DTL24 number(15,4)    default 0,
      MKT_UNTPRC_DTL25 number(15,4)    default 0,
      MKT_UNTPRC_DTL26 number(15,4)    default 0,
      MKT_UNTPRC_DTL27 number(15,4)    default 0,
      MKT_UNTPRC_DTL28 number(15,4)    default 0,
      MKT_UNTPRC_DTL29 number(15,4)    default 0,
      MKT_UNTPRC_DTL30 number(15,4)    default 0,
      DSC_UNTPRC_DTL1  number(15,4)    default 0,
      DSC_UNTPRC_DTL2  number(15,4)    default 0,
      DSC_UNTPRC_DTL3  number(15,4)    default 0,
      DSC_UNTPRC_DTL4  number(15,4)    default 0,
      DSC_UNTPRC_DTL5  number(15,4)    default 0,
      DSC_UNTPRC_DTL6  number(15,4)    default 0,
      DSC_UNTPRC_DTL7  number(15,4)    default 0,
      DSC_UNTPRC_DTL8  number(15,4)    default 0,
      DSC_UNTPRC_DTL9  number(15,4)    default 0,
      DSC_UNTPRC_DTL10 number(15,4)    default 0,
      DSC_UNTPRC_DTL11 number(15,4)    default 0,
      DSC_UNTPRC_DTL12 number(15,4)    default 0,
      DSC_UNTPRC_DTL13 number(15,4)    default 0,
      DSC_UNTPRC_DTL14 number(15,4)    default 0,
      DSC_UNTPRC_DTL15 number(15,4)    default 0,
      DSC_UNTPRC_DTL16 number(15,4)    default 0,
      DSC_UNTPRC_DTL17 number(15,4)    default 0,
      DSC_UNTPRC_DTL18 number(15,4)    default 0,
      DSC_UNTPRC_DTL19 number(15,4)    default 0,
      DSC_UNTPRC_DTL20 number(15,4)    default 0,
      DSC_UNTPRC_DTL21 number(15,4)    default 0,
      DSC_UNTPRC_DTL22 number(15,4)    default 0,
      DSC_UNTPRC_DTL23 number(15,4)    default 0,
      DSC_UNTPRC_DTL24 number(15,4)    default 0,
      DSC_UNTPRC_DTL25 number(15,4)    default 0,
      DSC_UNTPRC_DTL26 number(15,4)    default 0,
      DSC_UNTPRC_DTL27 number(15,4)    default 0,
      DSC_UNTPRC_DTL28 number(15,4)    default 0,
      DSC_UNTPRC_DTL29 number(15,4)    default 0,
      DSC_UNTPRC_DTL30 number(15,4)    default 0,
      SUM_UNTPRC_DTL1  number(15,4)    default 0,
      SUM_UNTPRC_DTL2  number(15,4)    default 0,
      SUM_UNTPRC_DTL3  number(15,4)    default 0,
      SUM_UNTPRC_DTL4  number(15,4)    default 0,
      SUM_UNTPRC_DTL5  number(15,4)    default 0,
      SUM_UNTPRC_DTL6  number(15,4)    default 0,
      SUM_UNTPRC_DTL7  number(15,4)    default 0,
      SUM_UNTPRC_DTL8  number(15,4)    default 0,
      SUM_UNTPRC_DTL9  number(15,4)    default 0,
      SUM_UNTPRC_DTL10 number(15,4)    default 0,
      SUM_UNTPRC_DTL11 number(15,4)    default 0,
      SUM_UNTPRC_DTL12 number(15,4)    default 0,
      SUM_UNTPRC_DTL13 number(15,4)    default 0,
      SUM_UNTPRC_DTL14 number(15,4)    default 0,
      SUM_UNTPRC_DTL15 number(15,4)    default 0,
      SUM_UNTPRC_DTL16 number(15,4)    default 0,
      SUM_UNTPRC_DTL17 number(15,4)    default 0,
      SUM_UNTPRC_DTL18 number(15,4)    default 0,
      SUM_UNTPRC_DTL19 number(15,4)    default 0,
      SUM_UNTPRC_DTL20 number(15,4)    default 0,
      SUM_UNTPRC_DTL21 number(15,4)    default 0,
      SUM_UNTPRC_DTL22 number(15,4)    default 0,
      SUM_UNTPRC_DTL23 number(15,4)    default 0,
      SUM_UNTPRC_DTL24 number(15,4)    default 0,
      SUM_UNTPRC_DTL25 number(15,4)    default 0,
      SUM_UNTPRC_DTL26 number(15,4)    default 0,
      SUM_UNTPRC_DTL27 number(15,4)    default 0,
      SUM_UNTPRC_DTL28 number(15,4)    default 0,
      SUM_UNTPRC_DTL29 number(15,4)    default 0,
      SUM_UNTPRC_DTL30 number(15,4)    default 0,
      CHANGE_REASON1   varchar2(8)     default ' ',
      CHANGE_REASON2   varchar2(8)     default ' ',
      CHANGE_REASON3   varchar2(8)     default ' ',
      REMARKS          varchar2(100)   default ' ',
      USER_ALPHA1      varchar2(10)    default ' ',
      USER_ALPHA2      varchar2(20)    default ' ',
      USER_ALPHA3      varchar2(30)    default ' ',
      USER_NUM1        number(11,4)    default 0,
      USER_NUM2        number(13,4)    default 0,
      USER_NUM3        number(15,4)    default 0,
      USER_DATE        date,
      USER_TIME        varchar2(6)     default ' ',
      LOCK_DATE        date,
      LOCK_TIME        varchar2(6)     default ' ',
      INSERT_DTM       varchar2(19)    default ' ',
      INSERT_PROGRAM   varchar2(30)    default ' ',
      INSERT_ID        varchar2(20)    default ' ',
      UPDATE_DTM       varchar2(19)    default ' ',
      UPDATE_PROGRAM   varchar2(30)    default ' ',
      UPDATE_ID        varchar2(20)    default ' ' )
      pctfree    5
      pctused    80
      initrans   1
      maxtrans   255
      tablespace DATA01
;
/*  Create primary key for table C_C111D  */
alter table GLOVIA.C_C111D
    add constraint PK_C_C111D primary key
           ( CCN,
             ITEM,
             REVISION,
             VENDOR,
             PUR_LOC,
             EFFBEG_DATE,
             IVEN_PQ_QTY )
             using index
             initrans   2
             maxtrans   255
             tablespace INDEX01
             pctfree    10
;
/*  Create table and column comments for table C_C111D  */
comment on table C_C111D is
'    çwîÉíPâøí≤íBîÔì‡ñÛ'
;
comment on column C_C111D.CCN is
'[Help=     Company ]
[Heading=     CCN ]
[Short=     CCN ]
[Paging=     CCN ]'
;
comment on column C_C111D.ITEM is
'[Help=     Item Identification ]
[Heading=     Item ]
[Short=     Item ]
[Paging=     Item ]'
;
comment on column C_C111D.REVISION is
'[Help=     Item Revision Identification ]
[Heading=     Revision ]
[Short=     Rev ]
[Paging=     Rev ]'
;
comment on column C_C111D.VENDOR is
'[Help=     Supplier Identification ]
[Heading=     Vendor ]
[Short=     Vendor ]
[Paging=     Vendor ]'
;
comment on column C_C111D.PUR_LOC is
'[Help=     Purchasing Location for the Supplier ]
[Heading=     Location ]
[Short=     Location ]
[Paging=     Location ]'
;
comment on column C_C111D.EFFBEG_DATE is
'[Help=     Effective beginning Date ... ]
[Heading=     Beg Date ]
[Short=     Beg Date ]
[Paging=     Beg Date ]'
;
comment on column C_C111D.IVEN_PQ_QTY is
'[Help=     Ending Effective Quantity for the Price ]
[Heading=     Effective End Quantity ]
[Short=     Eff End Qty ]
[Paging=     Eff End Qty ]'
;
comment on column C_C111D.EFFEND_DATE is
'[Help=     Effective Ending Date ... ]
[Heading=     End Date ]
[Short=     End Date ]
[Paging=     End Date ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL1 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL2 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL3 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL4 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL5 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL6 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL7 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL8 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL9 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL10 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL11 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL12 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL13 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL14 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL15 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL16 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL17 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL18 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL19 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL20 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL21 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL22 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL23 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL24 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL25 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL26 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL27 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL28 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL29 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.MKT_UNTPRC_DTL30 is
'[Help=     Market Unit Price Detail ]
[Heading=     Market Unit Price Detail ]
[Short=     MKT UNIT PRC DET ]
[Paging=     MKT UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL1 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL2 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL3 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL4 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL5 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL6 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL7 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL8 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL9 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL10 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL11 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL12 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL13 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL14 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL15 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL16 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL17 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL18 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL19 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL20 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL21 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL22 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL23 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL24 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL25 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL26 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL27 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL28 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL29 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.DSC_UNTPRC_DTL30 is
'[Help=     Discountable Unit Price Detail ]
[Heading=     Dsc Unit Price Detail ]
[Short=     DSC UNIT PRC DET ]
[Paging=     DSC UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL1 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL2 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL3 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL4 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL5 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL6 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL7 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL8 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL9 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL10 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL11 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL12 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL13 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL14 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL15 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL16 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL17 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL18 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL19 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL20 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL21 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL22 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL23 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL24 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL25 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL26 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL27 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL28 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL29 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.SUM_UNTPRC_DTL30 is
'[Help=     Sum Unit Price Detail ]
[Heading=     Sum Unit Price Detail ]
[Short=     SUM UNIT PRC DET ]
[Paging=     SUM UNIT PRC DET ]'
;
comment on column C_C111D.CHANGE_REASON1 is
'[Help=     Change Reason ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_C111D.CHANGE_REASON2 is
'[Help=     Change Reason ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_C111D.CHANGE_REASON3 is
'[Help=     Change Reason ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_C111D.REMARKS is
'[Help=     Remarks ]
[Heading=     Remarks ]
[Short=     Remarks ]
[Paging=     Remarks ]'
;
comment on column C_C111D.USER_ALPHA1 is
'[Help=     User Defined Alpha Field 1 ]
[Heading=     USER Alpha 1 ]
[Short=     Alpha 1 ]
[Paging=     Alpha 1 ]'
;
comment on column C_C111D.USER_ALPHA2 is
'[Help=     User Defined Alpha Field 2 ]
[Heading=     USER Alpha 2 ]
[Short=     Alpha 2 ]
[Paging=     Alpha 2 ]'
;
comment on column C_C111D.USER_ALPHA3 is
'[Help=     User Defined Alpha Field 3 ]
[Heading=     USER Alpha 3 ]
[Short=     Alpha 3 ]
[Paging=     Alpha 3 ]'
;
comment on column C_C111D.USER_NUM1 is
'[Help=     User Defined Numeric Field 1 ]
[Heading=     USER Num 1 ]
[Short=     Num 1 ]
[Paging=     Num 1 ]'
;
comment on column C_C111D.USER_NUM2 is
'[Help=     User Defined Numeric Field 2 ]
[Heading=     USER Num 2 ]
[Short=     Num 2 ]
[Paging=     Num 2 ]'
;
comment on column C_C111D.USER_NUM3 is
'[Help=     User Defined Numeric Field 3 ]
[Heading=     USER Num 3 ]
[Short=     Num 3 ]
[Paging=     Num 3 ]'
;
comment on column C_C111D.USER_DATE is
'[Help=     User Defined Date Field ]
[Heading=     USER Date ]
[Short=     USER Date ]
[Paging=     USER Date ]'
;
comment on column C_C111D.USER_TIME is
'[Help=     User Defined Time Field ]
[Heading=     USER Time ]
[Short=     Time ]
[Paging=     Time ]'
;
comment on column C_C111D.LOCK_DATE is
'[Help=     Date field for Lock Processing ]
[Heading=     Lock Date ]
[Short=     Lock Dte ]
[Paging=     Lock Dte ]'
;
comment on column C_C111D.LOCK_TIME is
'[Help=     Time field for Lock Processing ]
[Heading=     Lock Time ]
[Short=     Lock Time ]
[Paging=     Lock Time ]'
;
comment on column C_C111D.INSERT_DTM is
'[Help=     Insert Date and Time (Yyyy/MM/dd Hh24:Mi:Ss) ]
[Heading=     Insert Dtm ]
[Short=     Ins Dtm ]
[Paging=     Ins Dtm ]'
;
comment on column C_C111D.INSERT_PROGRAM is
'[Help=     Insert Program ]
[Heading=     Insert Program ]
[Short=     Insert Program ]
[Paging=     Insert Program ]'
;
comment on column C_C111D.INSERT_ID is
'[Help=     Insert ID ]
[Heading=     Insert ID ]
[Short=     Insert ID ]
[Paging=     Insert ID ]'
;
comment on column C_C111D.UPDATE_DTM is
'[Help=     Last update Date and Time (Yyyy/MM/dd Hh24:Mi:Ss) ]
[Heading=     Update Dtm ]
[Short=     Updt Dtm ]
[Paging=     Updt Dtm ]'
;
comment on column C_C111D.UPDATE_PROGRAM is
'[Help=     Last update Program ]
[Heading=     Update Program ]
[Short=     Updt Program ]
[Paging=     Updt Program ]'
;
comment on column C_C111D.UPDATE_ID is
'[Help=     Update ID ]
[Heading=     Update ID ]
[Short=     Updt ID ]
[Paging=     Updt ID ]'
;
spool off
exit
