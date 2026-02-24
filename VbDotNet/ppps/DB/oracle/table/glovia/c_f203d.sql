/***********************************************************************
 *                                                                     *
 *  Create Oracle Table and Alternate Key Index(es) for C_F203D.       *
 *                                                                     *
 *  Creation Date: 04/02/14  Time: 10:16:53  Oper: SYS  Term: TY000052 *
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
spool ../usersql/c_f203d.log
/*  Drop primary key for table C_F203D  */
alter table GLOVIA.C_F203D
    drop primary key cascade
;
create table GLOVIA.C_F203D
    ( CCN                  varchar2(6)     default ' ' not null,
      ITEM                 varchar2(30)    default ' ' not null,
      REVISION             varchar2(6)     default ' ' not null,
      YEAR_MONTH           varchar2(6)     default ' ' not null,
      BUY_UM               varchar2(2)     default ' ',
      REC_QTY              number(15,4)    default 0,
      MKT_REC_AMT_DTL1     number(13,2)    default 0,
      MKT_REC_AMT_DTL2     number(13,2)    default 0,
      MKT_REC_AMT_DTL3     number(13,2)    default 0,
      MKT_REC_AMT_DTL4     number(13,2)    default 0,
      MKT_REC_AMT_DTL5     number(13,2)    default 0,
      MKT_REC_AMT_DTL6     number(13,2)    default 0,
      MKT_REC_AMT_DTL7     number(13,2)    default 0,
      MKT_REC_AMT_DTL8     number(13,2)    default 0,
      MKT_REC_AMT_DTL9     number(13,2)    default 0,
      MKT_REC_AMT_DTL10    number(13,2)    default 0,
      MKT_REC_AMT_DTL11    number(13,2)    default 0,
      MKT_REC_AMT_DTL12    number(13,2)    default 0,
      MKT_REC_AMT_DTL13    number(13,2)    default 0,
      MKT_REC_AMT_DTL14    number(13,2)    default 0,
      MKT_REC_AMT_DTL15    number(13,2)    default 0,
      MKT_REC_AMT_DTL16    number(13,2)    default 0,
      MKT_REC_AMT_DTL17    number(13,2)    default 0,
      MKT_REC_AMT_DTL18    number(13,2)    default 0,
      MKT_REC_AMT_DTL19    number(13,2)    default 0,
      MKT_REC_AMT_DTL20    number(13,2)    default 0,
      MKT_REC_AMT_DTL21    number(13,2)    default 0,
      MKT_REC_AMT_DTL22    number(13,2)    default 0,
      MKT_REC_AMT_DTL23    number(13,2)    default 0,
      MKT_REC_AMT_DTL24    number(13,2)    default 0,
      MKT_REC_AMT_DTL25    number(13,2)    default 0,
      MKT_REC_AMT_DTL26    number(13,2)    default 0,
      MKT_REC_AMT_DTL27    number(13,2)    default 0,
      MKT_REC_AMT_DTL28    number(13,2)    default 0,
      MKT_REC_AMT_DTL29    number(13,2)    default 0,
      MKT_REC_AMT_DTL30    number(13,2)    default 0,
      DSC_REC_AMT_DTL1     number(13,2)    default 0,
      DSC_REC_AMT_DTL2     number(13,2)    default 0,
      DSC_REC_AMT_DTL3     number(13,2)    default 0,
      DSC_REC_AMT_DTL4     number(13,2)    default 0,
      DSC_REC_AMT_DTL5     number(13,2)    default 0,
      DSC_REC_AMT_DTL6     number(13,2)    default 0,
      DSC_REC_AMT_DTL7     number(13,2)    default 0,
      DSC_REC_AMT_DTL8     number(13,2)    default 0,
      DSC_REC_AMT_DTL9     number(13,2)    default 0,
      DSC_REC_AMT_DTL10    number(13,2)    default 0,
      DSC_REC_AMT_DTL11    number(13,2)    default 0,
      DSC_REC_AMT_DTL12    number(13,2)    default 0,
      DSC_REC_AMT_DTL13    number(13,2)    default 0,
      DSC_REC_AMT_DTL14    number(13,2)    default 0,
      DSC_REC_AMT_DTL15    number(13,2)    default 0,
      DSC_REC_AMT_DTL16    number(13,2)    default 0,
      DSC_REC_AMT_DTL17    number(13,2)    default 0,
      DSC_REC_AMT_DTL18    number(13,2)    default 0,
      DSC_REC_AMT_DTL19    number(13,2)    default 0,
      DSC_REC_AMT_DTL20    number(13,2)    default 0,
      DSC_REC_AMT_DTL21    number(13,2)    default 0,
      DSC_REC_AMT_DTL22    number(13,2)    default 0,
      DSC_REC_AMT_DTL23    number(13,2)    default 0,
      DSC_REC_AMT_DTL24    number(13,2)    default 0,
      DSC_REC_AMT_DTL25    number(13,2)    default 0,
      DSC_REC_AMT_DTL26    number(13,2)    default 0,
      DSC_REC_AMT_DTL27    number(13,2)    default 0,
      DSC_REC_AMT_DTL28    number(13,2)    default 0,
      DSC_REC_AMT_DTL29    number(13,2)    default 0,
      DSC_REC_AMT_DTL30    number(13,2)    default 0,
      SUM_REC_AMT_DTL1     number(13,2)    default 0,
      SUM_REC_AMT_DTL2     number(13,2)    default 0,
      SUM_REC_AMT_DTL3     number(13,2)    default 0,
      SUM_REC_AMT_DTL4     number(13,2)    default 0,
      SUM_REC_AMT_DTL5     number(13,2)    default 0,
      SUM_REC_AMT_DTL6     number(13,2)    default 0,
      SUM_REC_AMT_DTL7     number(13,2)    default 0,
      SUM_REC_AMT_DTL8     number(13,2)    default 0,
      SUM_REC_AMT_DTL9     number(13,2)    default 0,
      SUM_REC_AMT_DTL10    number(13,2)    default 0,
      SUM_REC_AMT_DTL11    number(13,2)    default 0,
      SUM_REC_AMT_DTL12    number(13,2)    default 0,
      SUM_REC_AMT_DTL13    number(13,2)    default 0,
      SUM_REC_AMT_DTL14    number(13,2)    default 0,
      SUM_REC_AMT_DTL15    number(13,2)    default 0,
      SUM_REC_AMT_DTL16    number(13,2)    default 0,
      SUM_REC_AMT_DTL17    number(13,2)    default 0,
      SUM_REC_AMT_DTL18    number(13,2)    default 0,
      SUM_REC_AMT_DTL19    number(13,2)    default 0,
      SUM_REC_AMT_DTL20    number(13,2)    default 0,
      SUM_REC_AMT_DTL21    number(13,2)    default 0,
      SUM_REC_AMT_DTL22    number(13,2)    default 0,
      SUM_REC_AMT_DTL23    number(13,2)    default 0,
      SUM_REC_AMT_DTL24    number(13,2)    default 0,
      SUM_REC_AMT_DTL25    number(13,2)    default 0,
      SUM_REC_AMT_DTL26    number(13,2)    default 0,
      SUM_REC_AMT_DTL27    number(13,2)    default 0,
      SUM_REC_AMT_DTL28    number(13,2)    default 0,
      SUM_REC_AMT_DTL29    number(13,2)    default 0,
      SUM_REC_AMT_DTL30    number(13,2)    default 0,
      MKT_REC_UNTPRC_DTL1  number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL2  number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL3  number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL4  number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL5  number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL6  number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL7  number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL8  number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL9  number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL10 number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL11 number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL12 number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL13 number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL14 number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL15 number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL16 number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL17 number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL18 number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL19 number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL20 number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL21 number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL22 number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL23 number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL24 number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL25 number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL26 number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL27 number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL28 number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL29 number(15,4)    default 0,
      MKT_REC_UNTPRC_DTL30 number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL1  number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL2  number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL3  number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL4  number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL5  number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL6  number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL7  number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL8  number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL9  number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL10 number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL11 number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL12 number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL13 number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL14 number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL15 number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL16 number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL17 number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL18 number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL19 number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL20 number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL21 number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL22 number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL23 number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL24 number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL25 number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL26 number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL27 number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL28 number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL29 number(15,4)    default 0,
      DSC_REC_UNTPRC_DTL30 number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL1  number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL2  number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL3  number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL4  number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL5  number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL6  number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL7  number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL8  number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL9  number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL10 number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL11 number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL12 number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL13 number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL14 number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL15 number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL16 number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL17 number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL18 number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL19 number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL20 number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL21 number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL22 number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL23 number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL24 number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL25 number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL26 number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL27 number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL28 number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL29 number(15,4)    default 0,
      SUM_REC_UNTPRC_DTL30 number(15,4)    default 0,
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
/*  Create primary key for table C_F203D  */
alter table GLOVIA.C_F203D
    add constraint PK_C_F203D primary key
           ( CCN,
             ITEM,
             REVISION,
             YEAR_MONTH )
             using index
             initrans   2
             maxtrans   255
             tablespace INDEX01
             pctfree    10
;
/*  Create table and column comments for table C_F203D  */
comment on table C_F203D is
'    受入実績集計（内訳）'
;
comment on column C_F203D.CCN is
'[Help=     Company ]
[Heading=     CCN ]
[Short=     CCN ]
[Paging=     CCN ]'
;
comment on column C_F203D.ITEM is
'[Help=     Item Identification ]
[Heading=     Item ]
[Short=     Item ]
[Paging=     Item ]'
;
comment on column C_F203D.REVISION is
'[Help=     Item Revision Identification ]
[Heading=     Revision ]
[Short=     Rev ]
[Paging=     Rev ]'
;
comment on column C_F203D.YEAR_MONTH is
'[Help=     Year Month ]
[Heading=     Year Month ]
[Short=     YR MO ]
[Paging=     YR MO ]'
;
comment on column C_F203D.BUY_UM is
'[Help=     Buying Unit of Measure ]
[Heading=     Buying UM ]
[Short=     Buy UM ]
[Paging=     Buy UM ]'
;
comment on column C_F203D.REC_QTY is
'[Help=     Receive Quantity ]
[Heading=     Receive Quantity ]
[Short=     Receive QTY ]
[Paging=     Receive QTY ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL1 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL2 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL3 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL4 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL5 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL6 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL7 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL8 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL9 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL10 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL11 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL12 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL13 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL14 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL15 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL16 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL17 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL18 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL19 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL20 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL21 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL22 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL23 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL24 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL25 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL26 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL27 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL28 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL29 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_AMT_DTL30 is
'[Help=     Market Receive Amount Detail ]
[Heading=     Market Receive Amount Detail ]
[Short=     MKT RECEIVE AMT DET ]
[Paging=     MKT REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL1 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL2 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL3 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL4 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL5 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL6 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL7 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL8 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL9 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL10 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL11 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL12 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL13 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL14 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL15 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL16 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL17 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL18 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL19 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL20 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL21 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL22 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL23 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL24 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL25 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL26 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL27 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL28 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL29 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.DSC_REC_AMT_DTL30 is
'[Help=     Discountable Receive Amount Detail ]
[Heading=     Dsc Receive Amount Detail ]
[Short=     DSC RECEIVE AMT DET ]
[Paging=     DSC REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL1 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL2 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL3 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL4 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL5 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL6 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL7 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL8 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL9 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL10 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL11 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL12 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL13 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL14 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL15 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL16 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL17 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL18 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL19 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL20 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL21 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL22 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL23 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL24 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL25 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL26 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL27 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL28 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL29 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.SUM_REC_AMT_DTL30 is
'[Help=     Sum Receive Amount Detail ]
[Heading=     Sum Receive Amount Detail ]
[Short=     SUM RECEIVE AMT DET ]
[Paging=     SUM REC AMT DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL1 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL2 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL3 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL4 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL5 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL6 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL7 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL8 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL9 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL10 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL11 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL12 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL13 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL14 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL15 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL16 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL17 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL18 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL19 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL20 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL21 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL22 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL23 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL24 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL25 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL26 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL27 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL28 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL29 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.MKT_REC_UNTPRC_DTL30 is
'[Help=     Market Receive Unit Price Detail ]
[Heading=     Market Rec Unit Price Detail ]
[Short=     MKT REC UNIT PRC DET ]
[Paging=     MKT REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL1 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL2 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL3 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL4 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL5 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL6 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL7 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL8 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL9 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL10 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL11 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL12 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL13 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL14 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL15 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL16 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL17 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL18 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL19 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL20 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL21 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL22 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL23 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL24 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL25 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL26 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL27 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL28 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL29 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.DSC_REC_UNTPRC_DTL30 is
'[Help=     Discountable Receive Unit Price Detail ]
[Heading=     Dsc Rec Unit Price Detail ]
[Short=     DSC REC UNIT PRC DET ]
[Paging=     DSC REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL1 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL2 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL3 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL4 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL5 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL6 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL7 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL8 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL9 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL10 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL11 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL12 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL13 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL14 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL15 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL16 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL17 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL18 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL19 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL20 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL21 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL22 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL23 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL24 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL25 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL26 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL27 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL28 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL29 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.SUM_REC_UNTPRC_DTL30 is
'[Help=     Sum Receive Unit Price Detail ]
[Heading=     Sum Rec Unit Price Detail ]
[Short=     SUM REC UNIT PRC DET ]
[Paging=     SUM REC UNIT PRC DET ]'
;
comment on column C_F203D.USER_ALPHA1 is
'[Help=     User Defined Alpha Field 1 ]
[Heading=     USER Alpha 1 ]
[Short=     Alpha 1 ]
[Paging=     Alpha 1 ]'
;
comment on column C_F203D.USER_ALPHA2 is
'[Help=     User Defined Alpha Field 2 ]
[Heading=     USER Alpha 2 ]
[Short=     Alpha 2 ]
[Paging=     Alpha 2 ]'
;
comment on column C_F203D.USER_ALPHA3 is
'[Help=     User Defined Alpha Field 3 ]
[Heading=     USER Alpha 3 ]
[Short=     Alpha 3 ]
[Paging=     Alpha 3 ]'
;
comment on column C_F203D.USER_NUM1 is
'[Help=     User Defined Numeric Field 1 ]
[Heading=     USER Num 1 ]
[Short=     Num 1 ]
[Paging=     Num 1 ]'
;
comment on column C_F203D.USER_NUM2 is
'[Help=     User Defined Numeric Field 2 ]
[Heading=     USER Num 2 ]
[Short=     Num 2 ]
[Paging=     Num 2 ]'
;
comment on column C_F203D.USER_NUM3 is
'[Help=     User Defined Numeric Field 3 ]
[Heading=     USER Num 3 ]
[Short=     Num 3 ]
[Paging=     Num 3 ]'
;
comment on column C_F203D.USER_DATE is
'[Help=     User Defined Date Field ]
[Heading=     USER Date ]
[Short=     USER Date ]
[Paging=     USER Date ]'
;
comment on column C_F203D.USER_TIME is
'[Help=     User Defined Time Field ]
[Heading=     USER Time ]
[Short=     Time ]
[Paging=     Time ]'
;
comment on column C_F203D.LOCK_DATE is
'[Help=     Date field for Lock Processing ]
[Heading=     Lock Date ]
[Short=     Lock Dte ]
[Paging=     Lock Dte ]'
;
comment on column C_F203D.LOCK_TIME is
'[Help=     Time field for Lock Processing ]
[Heading=     Lock Time ]
[Short=     Lock Time ]
[Paging=     Lock Time ]'
;
comment on column C_F203D.INSERT_DTM is
'[Help=     Insert Date and Time (Yyyy/MM/dd Hh24:Mi:Ss) ]
[Heading=     Insert Dtm ]
[Short=     Ins Dtm ]
[Paging=     Ins Dtm ]'
;
comment on column C_F203D.INSERT_PROGRAM is
'[Help=     Insert Program ]
[Heading=     Insert Program ]
[Short=     Insert Program ]
[Paging=     Insert Program ]'
;
comment on column C_F203D.INSERT_ID is
'[Help=     Insert ID ]
[Heading=     Insert ID ]
[Short=     Insert ID ]
[Paging=     Insert ID ]'
;
comment on column C_F203D.UPDATE_DTM is
'[Help=     Last update Date and Time (Yyyy/MM/dd Hh24:Mi:Ss) ]
[Heading=     Update Dtm ]
[Short=     Updt Dtm ]
[Paging=     Updt Dtm ]'
;
comment on column C_F203D.UPDATE_PROGRAM is
'[Help=     Last update Program ]
[Heading=     Update Program ]
[Short=     Updt Program ]
[Paging=     Updt Program ]'
;
comment on column C_F203D.UPDATE_ID is
'[Help=     Update ID ]
[Heading=     Update ID ]
[Short=     Updt ID ]
[Paging=     Updt ID ]'
;
spool off
exit
