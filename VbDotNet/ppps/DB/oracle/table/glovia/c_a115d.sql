/***********************************************************************
 *                                                                     *
 *  Create Oracle Table and Alternate Key Index(es) for C_A115D.       *
 *                                                                     *
 *  Creation Date: 04/17/14  Time: 10:31:52  Oper: SYS  Term: TY000287 *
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
spool ../usersql/c_a115d.log
/*  Drop primary key for table C_A115D  */
alter table GLOVIA.C_A115D
    drop primary key cascade
;
/*  Drop pk index for table C_A115D  */
drop index PK_C_A115D
;
create table GLOVIA.C_A115D
    ( CCN            varchar2(6)     default ' ' not null,
      ZONE_CD        varchar2(4)     default ' ' not null,
      MAS_LOC        varchar2(3)     default ' ' not null,
      LINE           varchar2(4)     default ' ' not null,
      LINE_NAME      varchar2(50)    default ' ',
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
/*  Create primary key for table C_A115D  */
alter table GLOVIA.C_A115D
    add constraint PK_C_A115D primary key
           ( CCN,
             ZONE_CD,
             MAS_LOC,
             LINE )
             using index
             initrans   2
             maxtrans   255
             tablespace DATA01
             pctfree    10
;
/*  Create table and column comments for table C_A115D  */
comment on table C_A115D is
'    ラインマスタ'
;
comment on column C_A115D.CCN is
'[Help=     Company ]
[Heading=     CCN ]
[Short=     CCN ]
[Paging=     CCN ]'
;
comment on column C_A115D.ZONE_CD is
'[Help=     Zone Code ]
[Heading=     Zone Code ]
[Short=     ZONE CD ]
[Paging=     ZONE CD ]'
;
comment on column C_A115D.MAS_LOC is
'[Help=     ML Identification ]
[Heading=     Mas Loc ]
[Short=     Mas Loc ]
[Paging=     Mas Loc ]'
;
comment on column C_A115D.LINE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A115D.LINE_NAME is
'[Help=     3 ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A115D.USER_ALPHA1 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A115D.USER_ALPHA2 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A115D.USER_ALPHA3 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A115D.USER_NUM1 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A115D.USER_NUM2 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A115D.USER_NUM3 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A115D.USER_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A115D.USER_TIME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A115D.LOCK_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A115D.LOCK_TIME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A115D.INSERT_DTM is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A115D.INSERT_PROGRAM is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A115D.INSERT_ID is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A115D.UPDATE_DTM is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A115D.UPDATE_PROGRAM is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A115D.UPDATE_ID is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
spool off
exit
