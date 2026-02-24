/***********************************************************************
 *                                                                     *
 *  Create Oracle Table and Alternate Key Index(es) for C_C113D.       *
 *                                                                     *
 *  Creation Date: 04/02/14  Time: 10:00:47  Oper: SYS  Term: TY000052 *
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
spool ../usersql/c_c113d.log
/*  Drop primary key for table C_C113D  */
alter table GLOVIA.C_C113D
    drop primary key cascade
;
create table GLOVIA.C_C113D
    ( CCN            varchar2(6)     default ' ' not null,
      TMC_UNIT_NO    varchar2(8)     default ' ' not null,
      EFFBEG_DATE    date                        not null,
      EFFEND_DATE    date,
      TMC_PRICE      number(15,4)    default 0,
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
/*  Create primary key for table C_C113D  */
alter table GLOVIA.C_C113D
    add constraint PK_C_C113D primary key
           ( CCN,
             TMC_UNIT_NO,
             EFFBEG_DATE )
             using index
             initrans   2
             maxtrans   255
             tablespace INDEX01
             pctfree    10
;
/*  Create table and column comments for table C_C113D  */
comment on table C_C113D is
'    ƒgƒˆƒ^‹¦’è’P‰¿'
;
comment on column C_C113D.CCN is
'[Help=     Company ]
[Heading=     CCN ]
[Short=     CCN ]
[Paging=     CCN ]'
;
comment on column C_C113D.TMC_UNIT_NO is
'[Help=     Toyota Motor Corporation Unit No. ]
[Heading=     TMC Unit No. ]
[Short=     TMC UNIT NO ]
[Paging=     TMC UNIT NO ]'
;
comment on column C_C113D.EFFBEG_DATE is
'[Help=     Effective beginning Date ... ]
[Heading=     Beg Date ]
[Short=     Beg Date ]
[Paging=     Beg Date ]'
;
comment on column C_C113D.EFFEND_DATE is
'[Help=     Effective Ending Date ... ]
[Heading=     End Date ]
[Short=     End Date ]
[Paging=     End Date ]'
;
comment on column C_C113D.TMC_PRICE is
'[Help=     Toyota Motor Corporation Price ]
[Heading=     TMC Price ]
[Short=     TMC PRC ]
[Paging=     TMC PRC ]'
;
comment on column C_C113D.USER_ALPHA1 is
'[Help=     User Defined Alpha Field 1 ]
[Heading=     USER Alpha 1 ]
[Short=     Alpha 1 ]
[Paging=     Alpha 1 ]'
;
comment on column C_C113D.USER_ALPHA2 is
'[Help=     User Defined Alpha Field 2 ]
[Heading=     USER Alpha 2 ]
[Short=     Alpha 2 ]
[Paging=     Alpha 2 ]'
;
comment on column C_C113D.USER_ALPHA3 is
'[Help=     User Defined Alpha Field 3 ]
[Heading=     USER Alpha 3 ]
[Short=     Alpha 3 ]
[Paging=     Alpha 3 ]'
;
comment on column C_C113D.USER_NUM1 is
'[Help=     User Defined Numeric Field 1 ]
[Heading=     USER Num 1 ]
[Short=     Num 1 ]
[Paging=     Num 1 ]'
;
comment on column C_C113D.USER_NUM2 is
'[Help=     User Defined Numeric Field 2 ]
[Heading=     USER Num 2 ]
[Short=     Num 2 ]
[Paging=     Num 2 ]'
;
comment on column C_C113D.USER_NUM3 is
'[Help=     User Defined Numeric Field 3 ]
[Heading=     USER Num 3 ]
[Short=     Num 3 ]
[Paging=     Num 3 ]'
;
comment on column C_C113D.USER_DATE is
'[Help=     User Defined Date Field ]
[Heading=     USER Date ]
[Short=     USER Date ]
[Paging=     USER Date ]'
;
comment on column C_C113D.USER_TIME is
'[Help=     User Defined Time Field ]
[Heading=     USER Time ]
[Short=     Time ]
[Paging=     Time ]'
;
comment on column C_C113D.LOCK_DATE is
'[Help=     Date field for Lock Processing ]
[Heading=     Lock Date ]
[Short=     Lock Dte ]
[Paging=     Lock Dte ]'
;
comment on column C_C113D.LOCK_TIME is
'[Help=     Time field for Lock Processing ]
[Heading=     Lock Time ]
[Short=     Lock Time ]
[Paging=     Lock Time ]'
;
comment on column C_C113D.INSERT_DTM is
'[Help=     Insert Date and Time (Yyyy/MM/dd Hh24:Mi:Ss) ]
[Heading=     Insert Dtm ]
[Short=     Ins Dtm ]
[Paging=     Ins Dtm ]'
;
comment on column C_C113D.INSERT_PROGRAM is
'[Help=     Insert Program ]
[Heading=     Insert Program ]
[Short=     Insert Program ]
[Paging=     Insert Program ]'
;
comment on column C_C113D.INSERT_ID is
'[Help=     Insert ID ]
[Heading=     Insert ID ]
[Short=     Insert ID ]
[Paging=     Insert ID ]'
;
comment on column C_C113D.UPDATE_DTM is
'[Help=     Last update Date and Time (Yyyy/MM/dd Hh24:Mi:Ss) ]
[Heading=     Update Dtm ]
[Short=     Updt Dtm ]
[Paging=     Updt Dtm ]'
;
comment on column C_C113D.UPDATE_PROGRAM is
'[Help=     Last update Program ]
[Heading=     Update Program ]
[Short=     Updt Program ]
[Paging=     Updt Program ]'
;
comment on column C_C113D.UPDATE_ID is
'[Help=     Update ID ]
[Heading=     Update ID ]
[Short=     Updt ID ]
[Paging=     Updt ID ]'
;
spool off
exit
