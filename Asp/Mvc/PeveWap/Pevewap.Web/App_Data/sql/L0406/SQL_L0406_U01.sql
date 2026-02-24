UPDATE
    C_L210D
SET
    APPROVAL_NO         = :approval_no
   ,APPROVAL_BNO        = :approval_bno
   ,ASSETS_NAME         = :assets_name
   ,ASSETS_SHORT_NAME   = :assets_short_name
   ,EXPENSES_FLAG       = :expenses_flag
   ,MODEL_NUMBER        = :model_number
   ,PLAN_BUMON_CODE     = :plan_bumon_code
   ,PLAN_BUMON_NAME     = :plan_bumon_name
   ,BUMON_CODE          = :bumon_code
   ,BUMON_NAME          = :bumon_name
   ,OFFICE_CODE         = :office_code
   ,SUBSIDY_CODE        = :subsidy_code
   ,REMARKS             = :remarks
   ,REPAY_EXPECTED_DATE = :repay_expected_date
   ,REPAY_DATE          = :repay_date
   ,LARGE_CLASS_CODE    = :large_class_code
   ,MIDDLE_CLASS_CODE   = :middle_class_code
   ,SMALL_CLASS_CODE    = :small_class_code
   ,ASSETS_USE_DTL_CODE = :assets_use_dtl_code
   ,ASSETS_ACCOUNT_CODE = :assets_account_code
   ,MAIN_VENDOR_CODE    = :main_vendor_code
   ,LOCK_DATE           = :lock_date
   ,LOCK_TIME           = :lock_time
   ,UPDATE_DTM          = :update_dtm
   ,UPDATE_PROGRAM      = :update_program
   ,UPDATE_ID           = :update_id
WHERE
    CCN       = :ccn
AND ASSETS_NO = :assets_no
AND REVISION  = :revision
AND LOCK_DATE = :load_lock_date
AND LOCK_TIME = :load_lock_time
