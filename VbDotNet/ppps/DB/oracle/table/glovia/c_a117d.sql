/***********************************************************************
 *                                                                     *
 *  Create Oracle Table and Alternate Key Index(es) for C_A117D.       *
 *                                                                     *
 *  Creation Date: 04/17/14  Time: 11:09:25  Oper: SYS  Term: TY000289 *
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
spool ../usersql/c_a117d.log
/*  Drop primary key for table C_A117D  */
alter table GLOVIA.C_A117D
    drop primary key cascade
;
/*  Drop pk index for table C_A117D  */
drop index PK_C_A117D
;
create table GLOVIA.C_A117D
    ( CCN            varchar2(6)     default ' ' not null,
      ZONE_CD        varchar2(4)     default ' ' not null,
      MAS_LOC        varchar2(3)     default ' ' not null,
      LINE           varchar2(4)     default ' ' not null,
      FUNCTION_      varchar2(8)     default ' ' not null,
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
/*  Create primary key for table C_A117D  */
alter table GLOVIA.C_A117D
    add constraint PK_C_A117D primary key
           ( CCN,
             ZONE_CD,
             MAS_LOC,
             LINE,
             FUNCTION_ )
             using index
             initrans   2
             maxtrans   255
             tablespace DATA01
             pctfree    10
;
/*  Create table and column comments for table C_A117D  */
comment on table C_A117D is
'    É]Å[ÉìçHíˆïRïtÉ}ÉXÉ^'
;
comment on column C_A117D.CCN is
'[Help=     Company ]
[Heading=     CCN ]
[Short=     CCN ]
[Paging=     CCN ]'
;
comment on column C_A117D.ZONE_CD is
'[Help=     Zone Code ]
[Heading=     Zone Code ]
[Short=     ZONE CD ]
[Paging=     ZONE CD ]'
;
comment on column C_A117D.MAS_LOC is
'[Help=     ML Identification ]
[Heading=     Mas Loc ]
[Short=     Mas Loc ]
[Paging=     Mas Loc ]'
;
comment on column C_A117D.LINE is
'[Help=     Line Number ]
[Heading=     Line ]
[Short=     Line ]
[Paging=     Line ]'
;
comment on column C_A117D.FUNCTION_ is
'[Help=     Function Name ]
[Heading=     Function ]
[Short=     Fun ]
[Paging=     Fun ]'
;
comment on column C_A117D.USER_ALPHA1 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A117D.USER_ALPHA2 is
'[Help=     User Defined Alpha Field 2 ]
[Heading=     USER Alpha 2 ]
[Short=     Alpha 2 ]
[Paging=     Alpha 2 ]'
;
comment on column C_A117D.USER_ALPHA3 is
'[Help=     User Defined Alpha Field 3 ]
[Heading=     USER Alpha 3 ]
[Short=     Alpha 3 ]
[Paging=     Alpha 3 ]'
;
comment on column C_A117D.USER_NUM1 is
'[Help=     User Defined Numeric Field 1 ]
[Heading=     USER Num 1 ]
[Short=     Num 1 ]
[Paging=     Num 1 ]'
;
comment on column C_A117D.USER_NUM2 is
'[Help=     User Defined Numeric Field 2 ]
[Heading=     USER Num 2 ]
[Short=     Num 2 ]
[Paging=     Num 2 ]'
;
comment on column C_A117D.USER_NUM3 is
'[Help=     User Defined Numeric Field 3 ]
[Heading=     USER Num 3 ]
[Short=     Num 3 ]
[Paging=     Num 3 ]'
;
comment on column C_A117D.USER_DATE is
'[Help=     User Defined Date Field ]
[Heading=     USER Date ]
[Short=     USER Date ]
[Paging=     USER Date ]'
;
comment on column C_A117D.USER_TIME is
'[Help=     User Defined Time Field ]
[Heading=     USER Time ]
[Short=     Time ]
[Paging=     Time ]'
;
comment on column C_A117D.LOCK_DATE is
'[Help=     Lock Date ]
[Heading=     Lock Date ]
[Short=     Lock Dte ]
[Paging=     Lock Dte ]'
;
comment on column C_A117D.LOCK_TIME is
'[Help=     Lock Time ]
[Heading=     Lock Time ]
[Short=     Lock Time ]
[Paging=     Lock Time ]'
;
comment on column C_A117D.INSERT_DTM is
'[Help=     Insert Dtm ]
[Heading=     Insert Dtm ]
[Short=     Ins Dtm ]
[Paging=     Ins Dtm ]'
;
comment on column C_A117D.INSERT_PROGRAM is
'[Help=     Insert Program ]
[Heading=     Insert Program ]
[Short=     Insert Program ]
[Paging=     Insert Program ]'
;
comment on column C_A117D.INSERT_ID is
'[Help=     Insert ID ]
[Heading=     Insert ID ]
[Short=     Insert ID ]
[Paging=     Insert ID ]'
;
comment on column C_A117D.UPDATE_DTM is
'[Help=     Update Dtm ]
[Heading=     Update Dtm ]
[Short=     Updt Dtm ]
[Paging=     Updt Dtm ]'
;
comment on column C_A117D.UPDATE_PROGRAM is
'[Help=     Update Program ]
[Heading=     Update Program ]
[Short=     Updt Program ]
[Paging=     Updt Program ]'
;
comment on column C_A117D.UPDATE_ID is
'[Help=     Update ID ]
[Heading=     Update ID ]
[Short=     Updt ID ]
[Paging=     Updt ID ]'
;
spool off
exit
