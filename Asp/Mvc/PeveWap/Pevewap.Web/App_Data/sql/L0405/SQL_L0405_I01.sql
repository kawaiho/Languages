INSERT
INTO C_L210D
(
    CCN
  , ASSETS_NO
  , REVISION
  , ASSETS_NAME
  , REMARKS
  , STATUS
  , APPROVAL_NO
  , APPROVAL_BNO
  , EXPENSES_FLAG
  , PLAN_BUMON_CODE
  , PLAN_BUMON_NAME
  , LOCK_DATE
  , LOCK_TIME
  , INSERT_DTM
  , INSERT_PROGRAM
  , INSERT_ID
  , UPDATE_DTM
  , UPDATE_PROGRAM
  , UPDATE_ID
) VALUES( 
    :ccn
  , '3' || TRIM( TO_CHAR( C_SEQ_L001.nextval, '00000' ) )
  , :revision
  , :assets_name
  , :remarks
  , :status
  , :approval_no
  , :approval_bno
  , :expenses_flag
  , :plan_bumon_code
  , :plan_bumon_name
  , :lock_date
  , :lock_time
  , :insert_dtm
  , :insert_program
  , :insert_id
  , :update_dtm
  , :update_program
  , :update_id
)