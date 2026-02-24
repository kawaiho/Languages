INSERT 
INTO C_L102D ( 
    CCN
  , USER_ID
  , MANAGE_BUDGET
  , UPDATE_FLAG
  , EFFBEG_DATE
  , EFFEND_DATE
  , LOCK_DATE
  , LOCK_TIME
  , INSERT_DTM
  , INSERT_PROGRAM
  , INSERT_ID
  , UPDATE_DTM
  , UPDATE_PROGRAM
  , UPDATE_ID
) 
VALUES ( 
    :ccn
  , :user_id
  , :manage_budget
  , :update_flag
  , TO_DATE(:effbeg_date,'YYYY.MM.DD')
  , TO_DATE(:effend_date,'YYYY.MM.DD')
  , TO_DATE(:lock_date,'YYYY.MM.DD')
  , :lock_time
  , :insert_dtm
  , :insert_program
  , :insert_id
  , :update_dtm
  , :update_program
  , :update_id
) 