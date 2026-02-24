INSERT
INTO C_L209D (
    CCN
  , PO_NUM
  , PO_LINE
  , ASSETS_NO
  , REVISION
  , DIVIDED_AMT
  , DIVIDED_DATE
  , REMARKS
  , LOCK_DATE
  , LOCK_TIME
  , INSERT_DTM
  , INSERT_PROGRAM
  , INSERT_ID
  , UPDATE_DTM
  , UPDATE_PROGRAM
  , UPDATE_ID
) VALUES (
    :ccn
  , :po_num
  , '0001'
  , :assets_no
  , :revision
  , :divided_amt
  , SYSDATE
  , :remarks
  , TRUNC( SYSDATE )
  , TO_CHAR( SYSDATE, 'HH24MISS' )
  , TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS' )
  , :insert_program
  , :insert_id
  , TO_CHAR( SYSDATE,  'YYYY/MM/DD HH24:MI:SS' )
  , :update_program
  , :update_id
)