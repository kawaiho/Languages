CREATE OR REPLACE VIEW C_L401V
  (CCN, PO_NUM, PO_LINE, ASSETS_NO, REVISION, DIVIDED_AMT, TOTAL_COUNT, 
  ASSETS_ACCOUNT_CODE, ASSETS_ACCOUNT_NAME) 
AS 
select        rank.CCN
            , rank.PO_NUM
            , rank.PO_LINE
            , rank.ASSETS_NO
            , rank.REVISION
            , rank.DIVIDED_AMT
            , cnt.TOTAL_COUNT
            , nvl( ass.ASSETS_ACCOUNT_CODE, ' ' ) as ASSETS_ACCOUNT_CODE
            , nvl( tp.DIV_DTL_NO_NAME,      ' ' ) as ASSETS_ACCOUNT_NAME
-- 発注振分実績情報
from        (
              select      dt.CCN
                        , dt.PO_NUM
                        , dt.PO_LINE
                        , dt.ASSETS_NO
                        , dt.REVISION
                        , dt.DIVIDED_AMT
                        , RANK() OVER (
                            PARTITION BY dt.CCN, dt.PO_NUM, dt.PO_LINE
                            ORDER BY dt.CCN, dt.PO_NUM, dt.PO_LINE, dt.DIVIDED_AMT DESC, dt.ASSETS_NO, dt.REVISION
                          ) RANK
              from        C_L209D dt
            ) rank
-- 発注振分実績情報 -> 振分件数
inner join  (
              select      dt.CCN
                        , dt.PO_NUM
                        , dt.PO_LINE
                        , COUNT( dt.CCN ) as TOTAL_COUNT
              from        C_L209D dt
              group by    dt.CCN
                        , dt.PO_NUM
                        , dt.PO_LINE
            ) cnt
  on          cnt.CCN       = rank.CCN
          and cnt.PO_NUM    = rank.PO_NUM
          and cnt.PO_LINE   = rank.PO_LINE
-- 固定資産管理台帳
inner join    C_L210D ass
  on          ass.CCN       = rank.CCN
          and ass.ASSETS_NO = rank.ASSETS_NO
          and ass.REVISION  = rank.REVISION
-- 区分明細マスタ -> 勘定科目名
left join    C_A120D tp
  on          tp.DIV_NO     = 'L00026'
          and tp.DIV_DTL_NO = ass.ASSETS_ACCOUNT_CODE
where         rank.RANK     = 1
group by      rank.CCN
            , rank.PO_NUM
            , rank.PO_LINE
            , rank.ASSETS_NO
            , rank.REVISION
            , rank.DIVIDED_AMT
            , cnt.TOTAL_COUNT
            , ass.ASSETS_ACCOUNT_CODE
            , tp.DIV_DTL_NO_NAME
order by      rank.CCN
            , rank.PO_NUM
            , rank.PO_LINE
/

COMMENT ON TABLE C_L401V IS '振分済み固定資産情報VIEW'
/

COMMENT ON COLUMN C_L401V.CCN IS '会社コード'
/

COMMENT ON COLUMN C_L401V.PO_NUM IS '伝票番号'
/

COMMENT ON COLUMN C_L401V.PO_LINE IS '明細番号'
/

COMMENT ON COLUMN C_L401V.ASSETS_NO IS '固定資産番号'
/

COMMENT ON COLUMN C_L401V.REVISION IS '版数'
/

COMMENT ON COLUMN C_L401V.DIVIDED_AMT IS '振分金額'
/

COMMENT ON COLUMN C_L401V.TOTAL_COUNT IS '振分件数'
/

COMMENT ON COLUMN C_L401V.ASSETS_ACCOUNT_CODE IS '固定資産勘定科目コード'
/

COMMENT ON COLUMN C_L401V.ASSETS_ACCOUNT_NAME IS '固定資産勘定科目名'
/
