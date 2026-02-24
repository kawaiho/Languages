/***********************************************************************
 *                                                                     *
 *  Create Oracle Table and Alternate Key Index(es) for C_W501D.       *
 *                                                                     *
 *  Creation Date: 05/15/14  Time: 13:36:45  Oper: SYS  Term: TY000754 *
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
spool ../usersql/c_w501d.log
/*  Drop primary key for table C_W501D  */
alter table GLOVIA.C_W501D
    drop primary key cascade
;
/*  Drop pk index for table C_W501D  */
drop index PK_C_W501D
;
create table GLOVIA.C_W501D
    ( CREATE_DATE      date                        not null,
      OUTPUT_TYPE      varchar2(4)     default ' ' not null,
      JOURNAL_TYPE     varchar2(4)     default ' ' not null,
      INPUT_NO         varchar2(8)     default ' ' not null,
      JOURNAL_DATE     varchar2(8)     default ' ' not null,
      LINE_NO          number(9,0)     default 0,
      ACCOUNT_TYPE     varchar2(1)     default ' ' not null,
      INPUT_SYS_TYPE   varchar2(3)     default ' ',
      CCN              varchar2(12)    default ' ',
      JOURNAL_NOTE     varchar2(192)   default ' ',
      ACCOUNT_CODE     varchar2(12)    default ' ',
      DEPARTMENT       varchar2(12)    default ' ',
      DETAIL           varchar2(12)    default ' ',
      SUMMARY_EXTEND_1 varchar2(12)    default ' ',
      SEARCH_EXTEND_1  varchar2(12)    default ' ',
      SEARCH_EXTEND_2  varchar2(12)    default ' ',
      SEARCH_EXTEND_3  varchar2(12)    default ' ',
      SEARCH_EXTEND_4  varchar2(12)    default ' ',
      SEARCH_EXTEND_5  varchar2(12)    default ' ',
      VENDOR           varchar2(12)    default ' ',
      SEGMENT_CODE     varchar2(12)    default ' ',
      PAYEE_VENDOR     varchar2(12)    default ' ',
      VAT_TYPE         varchar2(4)     default ' ',
      VAT_RATE_TYPE    varchar2(6)     default ' ',
      FUNC_CURRENCY    number(18,3)    default 0,
      REF_VAT_AMT      number(18,3)    default 0,
      TAX_TYPE         varchar2(1)     default ' ',
      REMARK           varchar2(192)   default ' ',
      CONTRACT_NO      varchar2(12)    default ' ',
      CURRENCY_TYPE    varchar2(4)     default ' ',
      CURRENCY_RATE    number(18,3)    default 0,
      TRAN_CURRENCY    number(18,3)    default 0,
      OUTPUT_FLAG      varchar2(1)     default ' ',
      OUTPUT_DATE      varchar2(19)    default ' ',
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
/*  Create primary key for table C_W501D  */
alter table GLOVIA.C_W501D
    add constraint PK_C_W501D primary key
           ( CREATE_DATE,
             OUTPUT_TYPE,
             JOURNAL_TYPE,
             INPUT_NO,
             JOURNAL_DATE,
             LINE_NO,
             ACCOUNT_TYPE )
             using index
             initrans   2
             maxtrans   255
             tablespace DATA01
             pctfree    10
;
/*  Create table and column comments for table C_W501D  */
comment on table C_W501D is
'    âÔåvòAågédñÛèÓïÒ'
;
comment on column C_W501D.CREATE_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.OUTPUT_TYPE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.JOURNAL_TYPE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.INPUT_NO is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.JOURNAL_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.LINE_NO is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.ACCOUNT_TYPE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.INPUT_SYS_TYPE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.CCN is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.JOURNAL_NOTE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.ACCOUNT_CODE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.DEPARTMENT is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.DETAIL is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.SUMMARY_EXTEND_1 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.SEARCH_EXTEND_1 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.SEARCH_EXTEND_2 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.SEARCH_EXTEND_3 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.SEARCH_EXTEND_4 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.SEARCH_EXTEND_5 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.VENDOR is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.SEGMENT_CODE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.PAYEE_VENDOR is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.VAT_TYPE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.VAT_RATE_TYPE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.FUNC_CURRENCY is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.REF_VAT_AMT is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.TAX_TYPE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.REMARK is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.CONTRACT_NO is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.CURRENCY_TYPE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.CURRENCY_RATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.TRAN_CURRENCY is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.OUTPUT_FLAG is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.OUTPUT_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.USER_ALPHA1 is
'[Help=     User Defined Alpha Field 1 ]
[Heading=     USER Alpha 1 ]
[Short=     Alpha 1 ]
[Paging=     Alpha 1 ]'
;
comment on column C_W501D.USER_ALPHA2 is
'[Help=     User Defined Alpha Field 2 ]
[Heading=     USER Alpha 2 ]
[Short=     Alpha 2 ]
[Paging=     Alpha 2 ]'
;
comment on column C_W501D.USER_ALPHA3 is
'[Help=     User Defined Alpha Field 3 ]
[Heading=     USER Alpha 3 ]
[Short=     Alpha 3 ]
[Paging=     Alpha 3 ]'
;
comment on column C_W501D.USER_NUM1 is
'[Help=     User Defined Numeric Field 1 ]
[Heading=     USER Num 1 ]
[Short=     Num 1 ]
[Paging=     Num 1 ]'
;
comment on column C_W501D.USER_NUM2 is
'[Help=     User Defined Numeric Field 2 ]
[Heading=     USER Num 2 ]
[Short=     Num 2 ]
[Paging=     Num 2 ]'
;
comment on column C_W501D.USER_NUM3 is
'[Help=     User Defined Numeric Field 3 ]
[Heading=     USER Num 3 ]
[Short=     Num 3 ]
[Paging=     Num 3 ]'
;
comment on column C_W501D.USER_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_W501D.USER_TIME is
'[Help=     User Defined Time Field ]
[Heading=     USER Time ]
[Short=     Time ]
[Paging=     Time ]'
;
comment on column C_W501D.LOCK_DATE is
'[Help=     Lock Date ]
[Heading=     Lock Date ]
[Short=     Lock Dte ]
[Paging=     Lock Dte ]'
;
comment on column C_W501D.LOCK_TIME is
'[Help=     Lock Time ]
[Heading=     Lock Time ]
[Short=     Lock Time ]
[Paging=     Lock Time ]'
;
comment on column C_W501D.INSERT_DTM is
'[Help=     Insert Dtm ]
[Heading=     Insert Dtm ]
[Short=     Ins Dtm ]
[Paging=     Ins Dtm ]'
;
comment on column C_W501D.INSERT_PROGRAM is
'[Help=     Insert Program ]
[Heading=     Insert Program ]
[Short=     Insert Program ]
[Paging=     Insert Program ]'
;
comment on column C_W501D.INSERT_ID is
'[Help=     Insert ID ]
[Heading=     Insert ID ]
[Short=     Insert ID ]
[Paging=     Insert ID ]'
;
comment on column C_W501D.UPDATE_DTM is
'[Help=     Update Dtm ]
[Heading=     Update Dtm ]
[Short=     Updt Dtm ]
[Paging=     Updt Dtm ]'
;
comment on column C_W501D.UPDATE_PROGRAM is
'[Help=     Update Program ]
[Heading=     Update Program ]
[Short=     Updt Program ]
[Paging=     Updt Program ]'
;
comment on column C_W501D.UPDATE_ID is
'[Help=     Update ID ]
[Heading=     Update ID ]
[Short=     Updt ID ]
[Paging=     Updt ID ]'
;
spool off
exit
