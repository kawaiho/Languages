/***********************************************************************
 *                                                                     *
 *  Create Oracle Table and Alternate Key Index(es) for C_D105D.       *
 *                                                                     *
 *  Creation Date: 04/09/14  Time: 10:55:46  Oper: SYS  Term: TY000204 *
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
spool ../usersql/c_d105d.log
/*  Drop primary key for table C_D105D  */
alter table GLOVIA.C_D105D
    drop primary key cascade
;
/*  Drop pk index for table C_D105D  */
drop index PK_C_D105D
;
create table GLOVIA.C_D105D
    ( CCN            varchar2(6)     default ' ' not null,
      CUSTOMER       varchar2(10)    default ' ' not null,
      CUS_BUY_LOC    varchar2(6)     default ' ' not null,
      CUS_SHIP_LOC   varchar2(6)     default ' ' not null,
      CUS_ITEM       varchar2(30)    default ' ' not null,
      CUS_REV        varchar2(6)     default ' ' not null,
      CS_CUSTOMER    varchar2(8)     default ' ' not null,
      CS_FACTORY     varchar2(2)     default ' ' not null,
      CS_DELV_LOC    varchar2(10)    default ' ' not null,
      EFFBEG_DATE    date                        not null,
      ZONE_CD        varchar2(4)     default ' ' not null,
      MAS_LOC        varchar2(3)     default ' ' not null,
      LINE           varchar2(4)     default ' ' not null,
      REP_FLG        varchar2(1)     default ' ',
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
/*  Create primary key for table C_D105D  */
alter table GLOVIA.C_D105D
    add constraint PK_C_D105D primary key
           ( CCN,
             CUSTOMER,
             CUS_BUY_LOC,
             CUS_SHIP_LOC,
             CUS_ITEM,
             CUS_REV,
             CS_CUSTOMER,
             CS_FACTORY,
             CS_DELV_LOC,
             EFFBEG_DATE,
             ZONE_CD,
             MAS_LOC,
             LINE )
             using index
             initrans   2
             maxtrans   255
             tablespace DATA01
             pctfree    10
;
/*  Create table and column comments for table C_D105D  */
comment on table C_D105D is
'    ãqêÊïiî‘Å^ÉâÉCÉìïRïtÉ}ÉXÉ^'
;
comment on column C_D105D.CCN is
'[Help=     Company ]
[Heading=     CCN ]
[Short=     CCN ]
[Paging=     CCN ]'
;
comment on column C_D105D.CUSTOMER is
'[Help=     Customer Identification ]
[Heading=     Customer ]
[Short=     Cust ]
[Paging=     Cust ]'
;
comment on column C_D105D.CUS_BUY_LOC is
'[Help=     Customer Buying Location ]
[Heading=     Buying Loc ]
[Short=     Buy Loc ]
[Paging=     Buy Loc ]'
;
comment on column C_D105D.CUS_SHIP_LOC is
'[Help=     Customer Ship-To Location ]
[Heading=     Ship-To Location ]
[Short=     Ship Loc ]
[Paging=     Ship Loc ]'
;
comment on column C_D105D.CUS_ITEM is
'[Help=     Customer"s Item Identification ]
[Heading=     Customer Item ]
[Short=     Cust Item ]
[Paging=     Cust Item ]'
;
comment on column C_D105D.CUS_REV is
'[Help=     Customer"s Item Revision Identification ]
[Heading=     Revision ]
[Short=     Rev ]
[Paging=     Rev ]'
;
comment on column C_D105D.CS_CUSTOMER is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D105D.CS_FACTORY is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D105D.CS_DELV_LOC is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D105D.EFFBEG_DATE is
'[Help=     Effective beginning Date ... ]
[Heading=     Beg Date ]
[Short=     Beg Date ]
[Paging=     Beg Date ]'
;
comment on column C_D105D.ZONE_CD is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D105D.MAS_LOC is
'[Help=     ML Identification ]
[Heading=     Mas Loc ]
[Short=     Mas Loc ]
[Paging=     Mas Loc ]'
;
comment on column C_D105D.LINE is
'[Help=     Line Number ]
[Heading=     Line ]
[Short=     Line ]
[Paging=     Line ]'
;
comment on column C_D105D.REP_FLG is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D105D.USER_ALPHA1 is
'[Help=     User Defined Alpha Field 1 ]
[Heading=     USER Alpha 1 ]
[Short=     Alpha 1 ]
[Paging=     Alpha 1 ]'
;
comment on column C_D105D.USER_ALPHA2 is
'[Help=     User Defined Alpha Field 2 ]
[Heading=     USER Alpha 2 ]
[Short=     Alpha 2 ]
[Paging=     Alpha 2 ]'
;
comment on column C_D105D.USER_ALPHA3 is
'[Help=     User Defined Alpha Field 3 ]
[Heading=     USER Alpha 3 ]
[Short=     Alpha 3 ]
[Paging=     Alpha 3 ]'
;
comment on column C_D105D.USER_NUM1 is
'[Help=     User Defined Numeric Field 1 ]
[Heading=     USER Num 1 ]
[Short=     Num 1 ]
[Paging=     Num 1 ]'
;
comment on column C_D105D.USER_NUM2 is
'[Help=     User Defined Numeric Field 2 ]
[Heading=     USER Num 2 ]
[Short=     Num 2 ]
[Paging=     Num 2 ]'
;
comment on column C_D105D.USER_NUM3 is
'[Help=     User Defined Numeric Field 3 ]
[Heading=     USER Num 3 ]
[Short=     Num 3 ]
[Paging=     Num 3 ]'
;
comment on column C_D105D.USER_DATE is
'[Help=     User Defined Date Field ]
[Heading=     USER Date ]
[Short=     USER Date ]
[Paging=     USER Date ]'
;
comment on column C_D105D.USER_TIME is
'[Help=     User Defined Time Field ]
[Heading=     USER Time ]
[Short=     Time ]
[Paging=     Time ]'
;
comment on column C_D105D.LOCK_DATE is
'[Help=     Lock Date ]
[Heading=     Lock Date ]
[Short=     Lock Dte ]
[Paging=     Lock Dte ]'
;
comment on column C_D105D.LOCK_TIME is
'[Help=     Lock Time ]
[Heading=     Lock Time ]
[Short=     Lock Time ]
[Paging=     Lock Time ]'
;
comment on column C_D105D.INSERT_DTM is
'[Help=     Insert Dtm ]
[Heading=     Insert Dtm ]
[Short=     Ins Dtm ]
[Paging=     Ins Dtm ]'
;
comment on column C_D105D.INSERT_PROGRAM is
'[Help=     Insert Program ]
[Heading=     Insert Program ]
[Short=     Insert Program ]
[Paging=     Insert Program ]'
;
comment on column C_D105D.INSERT_ID is
'[Help=     Insert ID ]
[Heading=     Insert ID ]
[Short=     Insert ID ]
[Paging=     Insert ID ]'
;
comment on column C_D105D.UPDATE_DTM is
'[Help=     Update Dtm ]
[Heading=     Update Dtm ]
[Short=     Updt Dtm ]
[Paging=     Updt Dtm ]'
;
comment on column C_D105D.UPDATE_PROGRAM is
'[Help=     Update Program ]
[Heading=     Update Program ]
[Short=     Updt Program ]
[Paging=     Updt Program ]'
;
comment on column C_D105D.UPDATE_ID is
'[Help=     Update ID ]
[Heading=     Update ID ]
[Short=     Updt ID ]
[Paging=     Updt ID ]'
;
spool off
exit
