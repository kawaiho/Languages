/***********************************************************************
 *                                                                     *
 *  Create Oracle Table and Alternate Key Index(es) for C_D103D.       *
 *                                                                     *
 *  Creation Date: 04/07/14  Time: 17:00:15  Oper: SYS  Term: TY000155 *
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
spool ../usersql/c_d103d.log
/*  Drop primary key for table C_D103D  */
alter table GLOVIA.C_D103D
    drop primary key cascade
;
/*  Drop pk index for table C_D103D  */
drop index PK_C_D103D
;
create table GLOVIA.C_D103D
    ( CCN                   varchar2(6)     default ' ' not null,
      CUSTOMER              varchar2(10)    default ' ' not null,
      CUS_SHIP_LOC          varchar2(6)     default ' ' not null,
      CS_CUSTOMER           varchar2(8)     default ' ' not null,
      CS_FACTORY            varchar2(2)     default ' ' not null,
      CS_DELV_LOC           varchar2(10)    default ' ' not null,
      CS_DELV_LOC_NAME      varchar2(50)    default ' ',
      CS_DELV_LOC_SHRT_NAME varchar2(20)    default ' ',
      SOCAL_ID              varchar2(8)     default ' ',
      REC_CD                varchar2(2)     default ' ',
      USER_ALPHA1           varchar2(10)    default ' ',
      USER_ALPHA2           varchar2(20)    default ' ',
      USER_ALPHA3           varchar2(30)    default ' ',
      USER_NUM1             number(11,4)    default 0,
      USER_NUM2             number(13,4)    default 0,
      USER_NUM3             number(15,4)    default 0,
      USER_DATE             date,
      USER_TIME             varchar2(6)     default ' ',
      LOCK_DATE             date,
      LOCK_TIME             varchar2(6)     default ' ',
      INSERT_DTM            varchar2(19)    default ' ',
      INSERT_PROGRAM        varchar2(30)    default ' ',
      INSERT_ID             varchar2(20)    default ' ',
      UPDATE_DTM            varchar2(19)    default ' ',
      UPDATE_PROGRAM        varchar2(30)    default ' ',
      UPDATE_ID             varchar2(20)    default ' ' )
      pctfree    5
      pctused    80
      initrans   1
      maxtrans   255
      tablespace DATA01
;
/*  Create primary key for table C_D103D  */
alter table GLOVIA.C_D103D
    add constraint PK_C_D103D primary key
           ( CCN,
             CUSTOMER,
             CUS_SHIP_LOC,
             CS_CUSTOMER,
             CS_FACTORY,
             CS_DELV_LOC )
             using index
             initrans   2
             maxtrans   255
             tablespace DATA01
             pctfree    10
;
/*  Create table and column comments for table C_D103D  */
comment on table C_D103D is
'    å⁄ãqî[ì¸èÍèäÉ}ÉXÉ^'
;
comment on column C_D103D.CCN is
'[Help=     Company ]
[Heading=     CCN ]
[Short=     CCN ]
[Paging=     CCN ]'
;
comment on column C_D103D.CUSTOMER is
'[Help=     Customer Identification ]
[Heading=     Customer ]
[Short=     Cust ]
[Paging=     Cust ]'
;
comment on column C_D103D.CUS_SHIP_LOC is
'[Help=     Customer Ship-To Location ]
[Heading=     Ship-To Location ]
[Short=     Ship Loc ]
[Paging=     Ship Loc ]'
;
comment on column C_D103D.CS_CUSTOMER is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D103D.CS_FACTORY is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D103D.CS_DELV_LOC is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D103D.CS_DELV_LOC_NAME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D103D.CS_DELV_LOC_SHRT_NAME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D103D.SOCAL_ID is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D103D.REC_CD is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D103D.USER_ALPHA1 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D103D.USER_ALPHA2 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D103D.USER_ALPHA3 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D103D.USER_NUM1 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D103D.USER_NUM2 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D103D.USER_NUM3 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D103D.USER_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D103D.USER_TIME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D103D.LOCK_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D103D.LOCK_TIME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D103D.INSERT_DTM is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D103D.INSERT_PROGRAM is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D103D.INSERT_ID is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D103D.UPDATE_DTM is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D103D.UPDATE_PROGRAM is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D103D.UPDATE_ID is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
spool off
exit
