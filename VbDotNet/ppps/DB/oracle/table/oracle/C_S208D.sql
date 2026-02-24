------------------------------------------------------------------
--  ***** テーブル作成用SQLスクリプト(DLL) *****
-- 【テーブル名】
-- 　　日本語名　　：TOPICS納品書発行
-- 　　英名（実名）：C_S208D
--                                   2018/04/25(Wed) 09:53:06
------------------------------------------------------------------

/*****************************************************************
-- 以下は「CREATE TABLE～」文(バックアップ作成)です。【実テーブル名_BACK】
CREATE TABLE C_S208D_BACK AS SELECT * FROM C_S208D
;
*****************************************************************/

/*****************************************************************
-- 以下は「DROP TABLE～」文です。
DROP TABLE C_S208D CASCADE CONSTRAINTS
;
*****************************************************************/

--以下は「CREATE TABLE～」文です。
CREATE TABLE C_S208D (
    CCN                             VARCHAR2(6) DEFAULT ' '  NOT NULL ,     -- 会社コード
    ORDER_DELV_NO                   VARCHAR2(5) DEFAULT ' '  NOT NULL ,     -- 発注納番
    VEN_OFFICE                      VARCHAR2(1) DEFAULT ' '  NOT NULL ,     -- 工場コード
    DELV_DATE                       VARCHAR2(8) DEFAULT ' '  NOT NULL ,     -- 納入日
    DELV_NUM                        VARCHAR2(2) DEFAULT ' '  NOT NULL ,     -- 納入便
    PAGE_NO                         NUMBER(2) DEFAULT 0  NOT NULL ,         -- 頁No
    VENDOR                          VARCHAR2(5) DEFAULT ' ' ,               -- 仕入先
    FACTORY_DIV                     VARCHAR2(1) DEFAULT ' ' ,               -- 仕入先工区
    RECV                            VARCHAR2(2) DEFAULT ' ' ,               -- 受入
    SHIP_LOC                        VARCHAR2(3) DEFAULT ' ' ,               -- 出荷場
    DELV                            VARCHAR2(4) DEFAULT ' ' ,               -- 納入先
    DELV_VEN_OFFICE                 VARCHAR2(1) DEFAULT ' ' ,               -- 納入先工区
    ORDER_DATE                      VARCHAR2(8) DEFAULT ' ' ,               -- 発注日
    KANBAN_ISSUE_FLG                VARCHAR2(1) DEFAULT ' ' ,               -- かんばん発行フラグ
    ORG_COMPANY                     VARCHAR2(10) DEFAULT ' ' ,              -- EDI発注元企業コード
    ORG_COMPANY_NAME                VARCHAR2(20) DEFAULT ' ' ,              -- EDI発注元企業名称
    ORG_VEN_OFFICE                  VARCHAR2(5) DEFAULT ' ' ,               -- EDI発注元工区コード
    ORG_VEN_OFFICE_NAME             VARCHAR2(12) DEFAULT ' ' ,              -- EDI発注元工場名称
    DEST_COMPANY                    VARCHAR2(10) DEFAULT ' ' ,              -- EDI納入先企業コード
    DEST_COMPANY_NAME               VARCHAR2(20) DEFAULT ' ' ,              -- EDI納入先企業名称
    DEST_VEN_OFFICE                 VARCHAR2(5) DEFAULT ' ' ,               -- EDI納入先工区コード
    DEST_VEN_OFFICE_NAME            VARCHAR2(12) DEFAULT ' ' ,              -- EDI納入先工場名称
    DEST_DELV_LOC                   VARCHAR2(5) DEFAULT ' ' ,               -- EDI納入場所
    SRC_COMPANY                     VARCHAR2(10) DEFAULT ' ' ,              -- EDI出荷元企業コード
    SRC_COMPANY_NAME                VARCHAR2(20) DEFAULT ' ' ,              -- EDI出荷元企業名称
    SRC_VEN_OFFICE                  VARCHAR2(5) DEFAULT ' ' ,               -- EDI出荷元工区コード
    SRC_VEN_OFFICE_NAME             VARCHAR2(12) DEFAULT ' ' ,              -- EDI出荷元工場名称
    SRC_SHIP_LOC                    VARCHAR2(5) DEFAULT ' ' ,               -- EDI出荷場所
    SRC_SHIP_LOC_NAME               VARCHAR2(12) DEFAULT ' ' ,              -- EDI出荷場所名称
    BUYER                           VARCHAR2(12) DEFAULT ' ' ,              -- EDI手配担当
    REGULAR_DIV                     VARCHAR2(1) DEFAULT ' ' ,               -- EDI定期不定期区分
    REGULAR_DIV_NAME                VARCHAR2(12) DEFAULT ' ' ,              -- EDI定期不定期区分名
    EDI_DELV_DATE                   VARCHAR2(8) DEFAULT ' ' ,               -- EDI納入日
    EDI_DELV_NUM                    VARCHAR2(2) DEFAULT ' ' ,               -- EDI納入便
    CAR_MAKER1                      VARCHAR2(40) DEFAULT ' ' ,              -- 納品書カーメーカエリアヘッダー１
    CAR_MAKER2                      VARCHAR2(40) DEFAULT ' ' ,              -- 納品書カーメーカエリアヘッダー２
    CAR_MAKER3                      VARCHAR2(40) DEFAULT ' ' ,              -- 納品書カーメーカエリアヘッダー３
    CAR_MAKER4                      VARCHAR2(40) DEFAULT ' ' ,              -- 納品書カーメーカエリアヘッダー４
    SLIP_DIV                        VARCHAR2(2) DEFAULT ' ' ,               -- EDI帳票区分
    APPL_DIV                        VARCHAR2(1) DEFAULT ' ' ,               -- EDI適用業務区分
    ISSUE_DATE                      VARCHAR2(8) DEFAULT ' ' ,               -- EDI発行日
    TOTAL_BOX_QTY                   NUMBER(4) DEFAULT 0 ,                   -- 総箱数
    DELV_NO                         VARCHAR2(8) DEFAULT ' ' ,               -- 納品書番号
    TOTAL_PAGE_NO                   NUMBER(2) DEFAULT 0 ,                   -- 総頁No
    END_COMMENT                     VARCHAR2(3) DEFAULT ' ' ,               -- ENDコメント
    D01_DTL_NO                      NUMBER(2) DEFAULT 0 ,                   -- 明細01明細行No
    D01_ITEM                        VARCHAR2(25) DEFAULT ' ' ,              -- 明細01EDI表示用品番
    D01_UNIF_NUM                    VARCHAR2(10) DEFAULT ' ' ,              -- 明細01EDI背番号
    D01_DELV_REQ_NO                 VARCHAR2(17) DEFAULT ' ' ,              -- 明細01EDI納入指示明細
    D01_ACM_QTY                     NUMBER(8) DEFAULT 0 ,                   -- 明細01EDI収容数
    D01_BOX_QTY                     NUMBER(4) DEFAULT 0 ,                   -- 明細01箱数
    D01_DELV_QTY                    NUMBER(8) DEFAULT 0 ,                   -- 明細01EDI納入数
    D01_ITEM_NAME                   VARCHAR2(30) DEFAULT ' ' ,              -- 明細01EDI品名
    D01_DELV_DTL_AREA               VARCHAR2(70) DEFAULT ' ' ,              -- 明細01EDI納品明細ｴﾘｱ
    D01_CUT_DIV                     VARCHAR2(1) DEFAULT ' ' ,               -- 明細01EDI打切区分
    D01_UNIT_PRICE                  NUMBER(24,4) DEFAULT 0 ,                -- 明細01単価
    D01_DELV_AMT                    NUMBER(13,2) DEFAULT 0 ,                -- 明細01納入便金額
    D01_BUDGET_GROUP                VARCHAR2(8) DEFAULT ' ' ,               -- 明細01予算単位コード
    D01_BUDGET_GROUP_NAME           VARCHAR2(50) DEFAULT ' ' ,              -- 明細01予算単位名称
    D02_DTL_NO                      NUMBER(2) DEFAULT 0 ,                   -- 明細02明細行No
    D02_ITEM                        VARCHAR2(25) DEFAULT ' ' ,              -- 明細02EDI表示用品番
    D02_UNIF_NUM                    VARCHAR2(10) DEFAULT ' ' ,              -- 明細02EDI背番号
    D02_DELV_REQ_NO                 VARCHAR2(17) DEFAULT ' ' ,              -- 明細02EDI納入指示明細
    D02_ACM_QTY                     NUMBER(8) DEFAULT 0 ,                   -- 明細02EDI収容数
    D02_BOX_QTY                     NUMBER(4) DEFAULT 0 ,                   -- 明細02箱数
    D02_DELV_QTY                    NUMBER(8) DEFAULT 0 ,                   -- 明細02EDI納入数
    D02_ITEM_NAME                   VARCHAR2(30) DEFAULT ' ' ,              -- 明細02EDI品名
    D02_DELV_DTL_AREA               VARCHAR2(70) DEFAULT ' ' ,              -- 明細02EDI納品明細ｴﾘｱ
    D02_CUT_DIV                     VARCHAR2(1) DEFAULT ' ' ,               -- 明細02EDI打切区分
    D02_UNIT_PRICE                  NUMBER(24,4) DEFAULT 0 ,                -- 明細02単価
    D02_DELV_AMT                    NUMBER(13,2) DEFAULT 0 ,                -- 明細02納入便金額
    D02_BUDGET_GROUP                VARCHAR2(8) DEFAULT ' ' ,               -- 明細02予算単位コード
    D02_BUDGET_GROUP_NAME           VARCHAR2(50) DEFAULT ' ' ,              -- 明細02予算単位名称
    D03_DTL_NO                      NUMBER(2) DEFAULT 0 ,                   -- 明細03明細行No
    D03_ITEM                        VARCHAR2(25) DEFAULT ' ' ,              -- 明細03EDI表示用品番
    D03_UNIF_NUM                    VARCHAR2(10) DEFAULT ' ' ,              -- 明細03EDI背番号
    D03_DELV_REQ_NO                 VARCHAR2(17) DEFAULT ' ' ,              -- 明細03EDI納入指示明細
    D03_ACM_QTY                     NUMBER(8) DEFAULT 0 ,                   -- 明細03EDI収容数
    D03_BOX_QTY                     NUMBER(4) DEFAULT 0 ,                   -- 明細03箱数
    D03_DELV_QTY                    NUMBER(8) DEFAULT 0 ,                   -- 明細03EDI納入数
    D03_ITEM_NAME                   VARCHAR2(30) DEFAULT ' ' ,              -- 明細03EDI品名
    D03_DELV_DTL_AREA               VARCHAR2(70) DEFAULT ' ' ,              -- 明細03EDI納品明細ｴﾘｱ
    D03_CUT_DIV                     VARCHAR2(1) DEFAULT ' ' ,               -- 明細03EDI打切区分
    D03_UNIT_PRICE                  NUMBER(24,4) DEFAULT 0 ,                -- 明細03単価
    D03_DELV_AMT                    NUMBER(13,2) DEFAULT 0 ,                -- 明細03納入便金額
    D03_BUDGET_GROUP                VARCHAR2(8) DEFAULT ' ' ,               -- 明細03予算単位コード
    D03_BUDGET_GROUP_NAME           VARCHAR2(50) DEFAULT ' ' ,              -- 明細03予算単位名称
    D04_DTL_NO                      NUMBER(2) DEFAULT 0 ,                   -- 明細04明細行No
    D04_ITEM                        VARCHAR2(25) DEFAULT ' ' ,              -- 明細04EDI表示用品番
    D04_UNIF_NUM                    VARCHAR2(10) DEFAULT ' ' ,              -- 明細04EDI背番号
    D04_DELV_REQ_NO                 VARCHAR2(17) DEFAULT ' ' ,              -- 明細04EDI納入指示明細
    D04_ACM_QTY                     NUMBER(8) DEFAULT 0 ,                   -- 明細04EDI収容数
    D04_BOX_QTY                     NUMBER(4) DEFAULT 0 ,                   -- 明細04箱数
    D04_DELV_QTY                    NUMBER(8) DEFAULT 0 ,                   -- 明細04EDI納入数
    D04_ITEM_NAME                   VARCHAR2(30) DEFAULT ' ' ,              -- 明細04EDI品名
    D04_DELV_DTL_AREA               VARCHAR2(70) DEFAULT ' ' ,              -- 明細04EDI納品明細ｴﾘｱ
    D04_CUT_DIV                     VARCHAR2(1) DEFAULT ' ' ,               -- 明細04EDI打切区分
    D04_UNIT_PRICE                  NUMBER(24,4) DEFAULT 0 ,                -- 明細04単価
    D04_DELV_AMT                    NUMBER(13,2) DEFAULT 0 ,                -- 明細04納入便金額
    D04_BUDGET_GROUP                VARCHAR2(8) DEFAULT ' ' ,               -- 明細04予算単位コード
    D04_BUDGET_GROUP_NAME           VARCHAR2(50) DEFAULT ' ' ,              -- 明細04予算単位名称
    D05_DTL_NO                      NUMBER(2) DEFAULT 0 ,                   -- 明細05明細行No
    D05_ITEM                        VARCHAR2(25) DEFAULT ' ' ,              -- 明細05EDI表示用品番
    D05_UNIF_NUM                    VARCHAR2(10) DEFAULT ' ' ,              -- 明細05EDI背番号
    D05_DELV_REQ_NO                 VARCHAR2(17) DEFAULT ' ' ,              -- 明細05EDI納入指示明細
    D05_ACM_QTY                     NUMBER(8) DEFAULT 0 ,                   -- 明細05EDI収容数
    D05_BOX_QTY                     NUMBER(4) DEFAULT 0 ,                   -- 明細05箱数
    D05_DELV_QTY                    NUMBER(8) DEFAULT 0 ,                   -- 明細05EDI納入数
    D05_ITEM_NAME                   VARCHAR2(30) DEFAULT ' ' ,              -- 明細05EDI品名
    D05_DELV_DTL_AREA               VARCHAR2(70) DEFAULT ' ' ,              -- 明細05EDI納品明細ｴﾘｱ
    D05_CUT_DIV                     VARCHAR2(1) DEFAULT ' ' ,               -- 明細05EDI打切区分
    D05_UNIT_PRICE                  NUMBER(24,4) DEFAULT 0 ,                -- 明細05単価
    D05_DELV_AMT                    NUMBER(13,2) DEFAULT 0 ,                -- 明細05納入便金額
    D05_BUDGET_GROUP                VARCHAR2(8) DEFAULT ' ' ,               -- 明細05予算単位コード
    D05_BUDGET_GROUP_NAME           VARCHAR2(50) DEFAULT ' ' ,              -- 明細05予算単位名称
    D06_DTL_NO                      NUMBER(2) DEFAULT 0 ,                   -- 明細06明細行No
    D06_ITEM                        VARCHAR2(25) DEFAULT ' ' ,              -- 明細06EDI表示用品番
    D06_UNIF_NUM                    VARCHAR2(10) DEFAULT ' ' ,              -- 明細06EDI背番号
    D06_DELV_REQ_NO                 VARCHAR2(17) DEFAULT ' ' ,              -- 明細06EDI納入指示明細
    D06_ACM_QTY                     NUMBER(8) DEFAULT 0 ,                   -- 明細06EDI収容数
    D06_BOX_QTY                     NUMBER(4) DEFAULT 0 ,                   -- 明細06箱数
    D06_DELV_QTY                    NUMBER(8) DEFAULT 0 ,                   -- 明細06EDI納入数
    D06_ITEM_NAME                   VARCHAR2(30) DEFAULT ' ' ,              -- 明細06EDI品名
    D06_DELV_DTL_AREA               VARCHAR2(70) DEFAULT ' ' ,              -- 明細06EDI納品明細ｴﾘｱ
    D06_CUT_DIV                     VARCHAR2(1) DEFAULT ' ' ,               -- 明細06EDI打切区分
    D06_UNIT_PRICE                  NUMBER(24,4) DEFAULT 0 ,                -- 明細06単価
    D06_DELV_AMT                    NUMBER(13,2) DEFAULT 0 ,                -- 明細06納入便金額
    D06_BUDGET_GROUP                VARCHAR2(8) DEFAULT ' ' ,               -- 明細06予算単位コード
    D06_BUDGET_GROUP_NAME           VARCHAR2(50) DEFAULT ' ' ,              -- 明細06予算単位名称
    D07_DTL_NO                      NUMBER(2) DEFAULT 0 ,                   -- 明細07明細行No
    D07_ITEM                        VARCHAR2(25) DEFAULT ' ' ,              -- 明細07EDI表示用品番
    D07_UNIF_NUM                    VARCHAR2(10) DEFAULT ' ' ,              -- 明細07EDI背番号
    D07_DELV_REQ_NO                 VARCHAR2(17) DEFAULT ' ' ,              -- 明細07EDI納入指示明細
    D07_ACM_QTY                     NUMBER(8) DEFAULT 0 ,                   -- 明細07EDI収容数
    D07_BOX_QTY                     NUMBER(4) DEFAULT 0 ,                   -- 明細07箱数
    D07_DELV_QTY                    NUMBER(8) DEFAULT 0 ,                   -- 明細07EDI納入数
    D07_ITEM_NAME                   VARCHAR2(30) DEFAULT ' ' ,              -- 明細07EDI品名
    D07_DELV_DTL_AREA               VARCHAR2(70) DEFAULT ' ' ,              -- 明細07EDI納品明細ｴﾘｱ
    D07_CUT_DIV                     VARCHAR2(1) DEFAULT ' ' ,               -- 明細07EDI打切区分
    D07_UNIT_PRICE                  NUMBER(24,4) DEFAULT 0 ,                -- 明細07単価
    D07_DELV_AMT                    NUMBER(13,2) DEFAULT 0 ,                -- 明細07納入便金額
    D07_BUDGET_GROUP                VARCHAR2(8) DEFAULT ' ' ,               -- 明細07予算単位コード
    D07_BUDGET_GROUP_NAME           VARCHAR2(50) DEFAULT ' ' ,              -- 明細07予算単位名称
    D08_DTL_NO                      NUMBER(2) DEFAULT 0 ,                   -- 明細08明細行No
    D08_ITEM                        VARCHAR2(25) DEFAULT ' ' ,              -- 明細08EDI表示用品番
    D08_UNIF_NUM                    VARCHAR2(10) DEFAULT ' ' ,              -- 明細08EDI背番号
    D08_DELV_REQ_NO                 VARCHAR2(17) DEFAULT ' ' ,              -- 明細08EDI納入指示明細
    D08_ACM_QTY                     NUMBER(8) DEFAULT 0 ,                   -- 明細08EDI収容数
    D08_BOX_QTY                     NUMBER(4) DEFAULT 0 ,                   -- 明細08箱数
    D08_DELV_QTY                    NUMBER(8) DEFAULT 0 ,                   -- 明細08EDI納入数
    D08_ITEM_NAME                   VARCHAR2(30) DEFAULT ' ' ,              -- 明細08EDI品名
    D08_DELV_DTL_AREA               VARCHAR2(70) DEFAULT ' ' ,              -- 明細08EDI納品明細ｴﾘｱ
    D08_CUT_DIV                     VARCHAR2(1) DEFAULT ' ' ,               -- 明細08EDI打切区分
    D08_UNIT_PRICE                  NUMBER(24,4) DEFAULT 0 ,                -- 明細08単価
    D08_DELV_AMT                    NUMBER(13,2) DEFAULT 0 ,                -- 明細08納入便金額
    D08_BUDGET_GROUP                VARCHAR2(8) DEFAULT ' ' ,               -- 明細08予算単位コード
    D08_BUDGET_GROUP_NAME           VARCHAR2(50) DEFAULT ' ' ,              -- 明細08予算単位名称
    D09_DTL_NO                      NUMBER(2) DEFAULT 0 ,                   -- 明細09明細行No
    D09_ITEM                        VARCHAR2(25) DEFAULT ' ' ,              -- 明細09EDI表示用品番
    D09_UNIF_NUM                    VARCHAR2(10) DEFAULT ' ' ,              -- 明細09EDI背番号
    D09_DELV_REQ_NO                 VARCHAR2(17) DEFAULT ' ' ,              -- 明細09EDI納入指示明細
    D09_ACM_QTY                     NUMBER(8) DEFAULT 0 ,                   -- 明細09EDI収容数
    D09_BOX_QTY                     NUMBER(4) DEFAULT 0 ,                   -- 明細09箱数
    D09_DELV_QTY                    NUMBER(8) DEFAULT 0 ,                   -- 明細09EDI納入数
    D09_ITEM_NAME                   VARCHAR2(30) DEFAULT ' ' ,              -- 明細09EDI品名
    D09_DELV_DTL_AREA               VARCHAR2(70) DEFAULT ' ' ,              -- 明細09EDI納品明細ｴﾘｱ
    D09_CUT_DIV                     VARCHAR2(1) DEFAULT ' ' ,               -- 明細09EDI打切区分
    D09_UNIT_PRICE                  NUMBER(24,4) DEFAULT 0 ,                -- 明細09単価
    D09_DELV_AMT                    NUMBER(13,2) DEFAULT 0 ,                -- 明細09納入便金額
    D09_BUDGET_GROUP                VARCHAR2(8) DEFAULT ' ' ,               -- 明細09予算単位コード
    D09_BUDGET_GROUP_NAME           VARCHAR2(50) DEFAULT ' ' ,              -- 明細09予算単位名称
    D10_DTL_NO                      NUMBER(2) DEFAULT 0 ,                   -- 明細10明細行No
    D10_ITEM                        VARCHAR2(25) DEFAULT ' ' ,              -- 明細10EDI表示用品番
    D10_UNIF_NUM                    VARCHAR2(10) DEFAULT ' ' ,              -- 明細10EDI背番号
    D10_DELV_REQ_NO                 VARCHAR2(17) DEFAULT ' ' ,              -- 明細10EDI納入指示明細
    D10_ACM_QTY                     NUMBER(8) DEFAULT 0 ,                   -- 明細10EDI収容数
    D10_BOX_QTY                     NUMBER(4) DEFAULT 0 ,                   -- 明細10箱数
    D10_DELV_QTY                    NUMBER(8) DEFAULT 0 ,                   -- 明細10EDI納入数
    D10_ITEM_NAME                   VARCHAR2(30) DEFAULT ' ' ,              -- 明細10EDI品名
    D10_DELV_DTL_AREA               VARCHAR2(70) DEFAULT ' ' ,              -- 明細10EDI納品明細ｴﾘｱ
    D10_CUT_DIV                     VARCHAR2(1) DEFAULT ' ' ,               -- 明細10EDI打切区分
    D10_UNIT_PRICE                  NUMBER(24,4) DEFAULT 0 ,                -- 明細10単価
    D10_DELV_AMT                    NUMBER(13,2) DEFAULT 0 ,                -- 明細10納入便金額
    D10_BUDGET_GROUP                VARCHAR2(8) DEFAULT ' ' ,               -- 明細10予算単位コード
    D10_BUDGET_GROUP_NAME           VARCHAR2(50) DEFAULT ' ' ,              -- 明細10予算単位名称
    BEF_ISSUE_DIV                   VARCHAR2(1) DEFAULT ' ' ,               -- 前工程発行区分
    FREE_SPACE                      VARCHAR2(100) DEFAULT ' ' ,             -- あき
    DELV_PRINT_FLG                  VARCHAR2(1) DEFAULT ' ' ,               -- 納品書印刷フラグ
    DELV_PRINT_DATE                 DATE ,                                  -- 納品書印刷日
    DELV_REPRINT_DATE               DATE ,                                  -- 納品書再印刷日
    ORDER_PRINT_FLG                 VARCHAR2(1) DEFAULT ' ' ,               -- 注文書印刷フラグ
    ORDER_PRINT_DATE                DATE ,                                  -- 注文書印刷日
    ORDER_REPRINT_DATE              DATE ,                                  -- 注文書再印刷日
    USER_ALPHA1                     VARCHAR2(10) DEFAULT ' ' ,              -- ユーザ英字１
    USER_ALPHA2                     VARCHAR2(20) DEFAULT ' ' ,              -- ユーザ英字２
    USER_ALPHA3                     VARCHAR2(30) DEFAULT ' ' ,              -- ユーザ英字３
    USER_NUM1                       NUMBER(11,4) DEFAULT 0 ,                -- ユーザ数字１
    USER_NUM2                       NUMBER(13,4) DEFAULT 0 ,                -- ユーザ数字２
    USER_NUM3                       NUMBER(15,4) DEFAULT 0 ,                -- ユーザ数字３
    USER_DATE                       DATE ,                                  -- ユーザ日付
    USER_TIME                       VARCHAR2(6) DEFAULT ' ' ,               -- ユーザ時間
    LOCK_DATE                       DATE ,                                  -- タイムスタンプ日付
    LOCK_TIME                       VARCHAR2(6) DEFAULT ' ' ,               -- タイムスタンプ時刻
    INSERT_DTM                      VARCHAR2(19) DEFAULT ' ' ,              -- データ登録日時
    INSERT_PROGRAM                  VARCHAR2(30) DEFAULT ' ' ,              -- データ登録元プログラム
    INSERT_ID                       VARCHAR2(20) DEFAULT ' ' ,              -- データ登録元リソース
    UPDATE_DTM                      VARCHAR2(19) DEFAULT ' ' ,              -- データ更新日時
    UPDATE_PROGRAM                  VARCHAR2(30) DEFAULT ' ' ,              -- データ更新元プログラム
    UPDATE_ID                       VARCHAR2(20) DEFAULT ' ' )              -- データ更新元リソース
    PCTFREE 10 PCTUSED 40
    TABLESPACE DATA1
    STORAGE ( INITIAL 170215K NEXT 17022K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

COMMENT ON TABLE C_S208D IS 'TOPICS納品書発行';

COMMENT ON COLUMN C_S208D.CCN IS '会社コード';
COMMENT ON COLUMN C_S208D.ORDER_DELV_NO IS '発注納番';
COMMENT ON COLUMN C_S208D.VEN_OFFICE IS '工場コード';
COMMENT ON COLUMN C_S208D.DELV_DATE IS '納入日';
COMMENT ON COLUMN C_S208D.DELV_NUM IS '納入便';
COMMENT ON COLUMN C_S208D.PAGE_NO IS '頁No';
COMMENT ON COLUMN C_S208D.VENDOR IS '仕入先';
COMMENT ON COLUMN C_S208D.FACTORY_DIV IS '仕入先工区';
COMMENT ON COLUMN C_S208D.RECV IS '受入';
COMMENT ON COLUMN C_S208D.SHIP_LOC IS '出荷場';
COMMENT ON COLUMN C_S208D.DELV IS '納入先';
COMMENT ON COLUMN C_S208D.DELV_VEN_OFFICE IS '納入先工区';
COMMENT ON COLUMN C_S208D.ORDER_DATE IS '発注日';
COMMENT ON COLUMN C_S208D.KANBAN_ISSUE_FLG IS 'かんばん発行フラグ';
COMMENT ON COLUMN C_S208D.ORG_COMPANY IS 'EDI発注元企業コード';
COMMENT ON COLUMN C_S208D.ORG_COMPANY_NAME IS 'EDI発注元企業名称';
COMMENT ON COLUMN C_S208D.ORG_VEN_OFFICE IS 'EDI発注元工区コード';
COMMENT ON COLUMN C_S208D.ORG_VEN_OFFICE_NAME IS 'EDI発注元工場名称';
COMMENT ON COLUMN C_S208D.DEST_COMPANY IS 'EDI納入先企業コード';
COMMENT ON COLUMN C_S208D.DEST_COMPANY_NAME IS 'EDI納入先企業名称';
COMMENT ON COLUMN C_S208D.DEST_VEN_OFFICE IS 'EDI納入先工区コード';
COMMENT ON COLUMN C_S208D.DEST_VEN_OFFICE_NAME IS 'EDI納入先工場名称';
COMMENT ON COLUMN C_S208D.DEST_DELV_LOC IS 'EDI納入場所';
COMMENT ON COLUMN C_S208D.SRC_COMPANY IS 'EDI出荷元企業コード';
COMMENT ON COLUMN C_S208D.SRC_COMPANY_NAME IS 'EDI出荷元企業名称';
COMMENT ON COLUMN C_S208D.SRC_VEN_OFFICE IS 'EDI出荷元工区コード';
COMMENT ON COLUMN C_S208D.SRC_VEN_OFFICE_NAME IS 'EDI出荷元工場名称';
COMMENT ON COLUMN C_S208D.SRC_SHIP_LOC IS 'EDI出荷場所';
COMMENT ON COLUMN C_S208D.SRC_SHIP_LOC_NAME IS 'EDI出荷場所名称';
COMMENT ON COLUMN C_S208D.BUYER IS 'EDI手配担当';
COMMENT ON COLUMN C_S208D.REGULAR_DIV IS 'EDI定期不定期区分';
COMMENT ON COLUMN C_S208D.REGULAR_DIV_NAME IS 'EDI定期不定期区分名';
COMMENT ON COLUMN C_S208D.EDI_DELV_DATE IS 'EDI納入日';
COMMENT ON COLUMN C_S208D.EDI_DELV_NUM IS 'EDI納入便';
COMMENT ON COLUMN C_S208D.CAR_MAKER1 IS '納品書カーメーカエリアヘッダー１';
COMMENT ON COLUMN C_S208D.CAR_MAKER2 IS '納品書カーメーカエリアヘッダー２';
COMMENT ON COLUMN C_S208D.CAR_MAKER3 IS '納品書カーメーカエリアヘッダー３';
COMMENT ON COLUMN C_S208D.CAR_MAKER4 IS '納品書カーメーカエリアヘッダー４';
COMMENT ON COLUMN C_S208D.SLIP_DIV IS 'EDI帳票区分';
COMMENT ON COLUMN C_S208D.APPL_DIV IS 'EDI適用業務区分';
COMMENT ON COLUMN C_S208D.ISSUE_DATE IS 'EDI発行日';
COMMENT ON COLUMN C_S208D.TOTAL_BOX_QTY IS '総箱数';
COMMENT ON COLUMN C_S208D.DELV_NO IS '納品書番号';
COMMENT ON COLUMN C_S208D.TOTAL_PAGE_NO IS '総頁No';
COMMENT ON COLUMN C_S208D.END_COMMENT IS 'ENDコメント';
COMMENT ON COLUMN C_S208D.D01_DTL_NO IS '明細01明細行No';
COMMENT ON COLUMN C_S208D.D01_ITEM IS '明細01EDI表示用品番';
COMMENT ON COLUMN C_S208D.D01_UNIF_NUM IS '明細01EDI背番号';
COMMENT ON COLUMN C_S208D.D01_DELV_REQ_NO IS '明細01EDI納入指示明細';
COMMENT ON COLUMN C_S208D.D01_ACM_QTY IS '明細01EDI収容数';
COMMENT ON COLUMN C_S208D.D01_BOX_QTY IS '明細01箱数';
COMMENT ON COLUMN C_S208D.D01_DELV_QTY IS '明細01EDI納入数';
COMMENT ON COLUMN C_S208D.D01_ITEM_NAME IS '明細01EDI品名';
COMMENT ON COLUMN C_S208D.D01_DELV_DTL_AREA IS '明細01EDI納品明細ｴﾘｱ';
COMMENT ON COLUMN C_S208D.D01_CUT_DIV IS '明細01EDI打切区分';
COMMENT ON COLUMN C_S208D.D01_UNIT_PRICE IS '明細01単価';
COMMENT ON COLUMN C_S208D.D01_DELV_AMT IS '明細01納入便金額';
COMMENT ON COLUMN C_S208D.D01_BUDGET_GROUP IS '明細01予算単位コード';
COMMENT ON COLUMN C_S208D.D01_BUDGET_GROUP_NAME IS '明細01予算単位名称';
COMMENT ON COLUMN C_S208D.D02_DTL_NO IS '明細02明細行No';
COMMENT ON COLUMN C_S208D.D02_ITEM IS '明細02EDI表示用品番';
COMMENT ON COLUMN C_S208D.D02_UNIF_NUM IS '明細02EDI背番号';
COMMENT ON COLUMN C_S208D.D02_DELV_REQ_NO IS '明細02EDI納入指示明細';
COMMENT ON COLUMN C_S208D.D02_ACM_QTY IS '明細02EDI収容数';
COMMENT ON COLUMN C_S208D.D02_BOX_QTY IS '明細02箱数';
COMMENT ON COLUMN C_S208D.D02_DELV_QTY IS '明細02EDI納入数';
COMMENT ON COLUMN C_S208D.D02_ITEM_NAME IS '明細02EDI品名';
COMMENT ON COLUMN C_S208D.D02_DELV_DTL_AREA IS '明細02EDI納品明細ｴﾘｱ';
COMMENT ON COLUMN C_S208D.D02_CUT_DIV IS '明細02EDI打切区分';
COMMENT ON COLUMN C_S208D.D02_UNIT_PRICE IS '明細02単価';
COMMENT ON COLUMN C_S208D.D02_DELV_AMT IS '明細02納入便金額';
COMMENT ON COLUMN C_S208D.D02_BUDGET_GROUP IS '明細02予算単位コード';
COMMENT ON COLUMN C_S208D.D02_BUDGET_GROUP_NAME IS '明細02予算単位名称';
COMMENT ON COLUMN C_S208D.D03_DTL_NO IS '明細03明細行No';
COMMENT ON COLUMN C_S208D.D03_ITEM IS '明細03EDI表示用品番';
COMMENT ON COLUMN C_S208D.D03_UNIF_NUM IS '明細03EDI背番号';
COMMENT ON COLUMN C_S208D.D03_DELV_REQ_NO IS '明細03EDI納入指示明細';
COMMENT ON COLUMN C_S208D.D03_ACM_QTY IS '明細03EDI収容数';
COMMENT ON COLUMN C_S208D.D03_BOX_QTY IS '明細03箱数';
COMMENT ON COLUMN C_S208D.D03_DELV_QTY IS '明細03EDI納入数';
COMMENT ON COLUMN C_S208D.D03_ITEM_NAME IS '明細03EDI品名';
COMMENT ON COLUMN C_S208D.D03_DELV_DTL_AREA IS '明細03EDI納品明細ｴﾘｱ';
COMMENT ON COLUMN C_S208D.D03_CUT_DIV IS '明細03EDI打切区分';
COMMENT ON COLUMN C_S208D.D03_UNIT_PRICE IS '明細03単価';
COMMENT ON COLUMN C_S208D.D03_DELV_AMT IS '明細03納入便金額';
COMMENT ON COLUMN C_S208D.D03_BUDGET_GROUP IS '明細03予算単位コード';
COMMENT ON COLUMN C_S208D.D03_BUDGET_GROUP_NAME IS '明細03予算単位名称';
COMMENT ON COLUMN C_S208D.D04_DTL_NO IS '明細04明細行No';
COMMENT ON COLUMN C_S208D.D04_ITEM IS '明細04EDI表示用品番';
COMMENT ON COLUMN C_S208D.D04_UNIF_NUM IS '明細04EDI背番号';
COMMENT ON COLUMN C_S208D.D04_DELV_REQ_NO IS '明細04EDI納入指示明細';
COMMENT ON COLUMN C_S208D.D04_ACM_QTY IS '明細04EDI収容数';
COMMENT ON COLUMN C_S208D.D04_BOX_QTY IS '明細04箱数';
COMMENT ON COLUMN C_S208D.D04_DELV_QTY IS '明細04EDI納入数';
COMMENT ON COLUMN C_S208D.D04_ITEM_NAME IS '明細04EDI品名';
COMMENT ON COLUMN C_S208D.D04_DELV_DTL_AREA IS '明細04EDI納品明細ｴﾘｱ';
COMMENT ON COLUMN C_S208D.D04_CUT_DIV IS '明細04EDI打切区分';
COMMENT ON COLUMN C_S208D.D04_UNIT_PRICE IS '明細04単価';
COMMENT ON COLUMN C_S208D.D04_DELV_AMT IS '明細04納入便金額';
COMMENT ON COLUMN C_S208D.D04_BUDGET_GROUP IS '明細04予算単位コード';
COMMENT ON COLUMN C_S208D.D04_BUDGET_GROUP_NAME IS '明細04予算単位名称';
COMMENT ON COLUMN C_S208D.D05_DTL_NO IS '明細05明細行No';
COMMENT ON COLUMN C_S208D.D05_ITEM IS '明細05EDI表示用品番';
COMMENT ON COLUMN C_S208D.D05_UNIF_NUM IS '明細05EDI背番号';
COMMENT ON COLUMN C_S208D.D05_DELV_REQ_NO IS '明細05EDI納入指示明細';
COMMENT ON COLUMN C_S208D.D05_ACM_QTY IS '明細05EDI収容数';
COMMENT ON COLUMN C_S208D.D05_BOX_QTY IS '明細05箱数';
COMMENT ON COLUMN C_S208D.D05_DELV_QTY IS '明細05EDI納入数';
COMMENT ON COLUMN C_S208D.D05_ITEM_NAME IS '明細05EDI品名';
COMMENT ON COLUMN C_S208D.D05_DELV_DTL_AREA IS '明細05EDI納品明細ｴﾘｱ';
COMMENT ON COLUMN C_S208D.D05_CUT_DIV IS '明細05EDI打切区分';
COMMENT ON COLUMN C_S208D.D05_UNIT_PRICE IS '明細05単価';
COMMENT ON COLUMN C_S208D.D05_DELV_AMT IS '明細05納入便金額';
COMMENT ON COLUMN C_S208D.D05_BUDGET_GROUP IS '明細05予算単位コード';
COMMENT ON COLUMN C_S208D.D05_BUDGET_GROUP_NAME IS '明細05予算単位名称';
COMMENT ON COLUMN C_S208D.D06_DTL_NO IS '明細06明細行No';
COMMENT ON COLUMN C_S208D.D06_ITEM IS '明細06EDI表示用品番';
COMMENT ON COLUMN C_S208D.D06_UNIF_NUM IS '明細06EDI背番号';
COMMENT ON COLUMN C_S208D.D06_DELV_REQ_NO IS '明細06EDI納入指示明細';
COMMENT ON COLUMN C_S208D.D06_ACM_QTY IS '明細06EDI収容数';
COMMENT ON COLUMN C_S208D.D06_BOX_QTY IS '明細06箱数';
COMMENT ON COLUMN C_S208D.D06_DELV_QTY IS '明細06EDI納入数';
COMMENT ON COLUMN C_S208D.D06_ITEM_NAME IS '明細06EDI品名';
COMMENT ON COLUMN C_S208D.D06_DELV_DTL_AREA IS '明細06EDI納品明細ｴﾘｱ';
COMMENT ON COLUMN C_S208D.D06_CUT_DIV IS '明細06EDI打切区分';
COMMENT ON COLUMN C_S208D.D06_UNIT_PRICE IS '明細06単価';
COMMENT ON COLUMN C_S208D.D06_DELV_AMT IS '明細06納入便金額';
COMMENT ON COLUMN C_S208D.D06_BUDGET_GROUP IS '明細06予算単位コード';
COMMENT ON COLUMN C_S208D.D06_BUDGET_GROUP_NAME IS '明細06予算単位名称';
COMMENT ON COLUMN C_S208D.D07_DTL_NO IS '明細07明細行No';
COMMENT ON COLUMN C_S208D.D07_ITEM IS '明細07EDI表示用品番';
COMMENT ON COLUMN C_S208D.D07_UNIF_NUM IS '明細07EDI背番号';
COMMENT ON COLUMN C_S208D.D07_DELV_REQ_NO IS '明細07EDI納入指示明細';
COMMENT ON COLUMN C_S208D.D07_ACM_QTY IS '明細07EDI収容数';
COMMENT ON COLUMN C_S208D.D07_BOX_QTY IS '明細07箱数';
COMMENT ON COLUMN C_S208D.D07_DELV_QTY IS '明細07EDI納入数';
COMMENT ON COLUMN C_S208D.D07_ITEM_NAME IS '明細07EDI品名';
COMMENT ON COLUMN C_S208D.D07_DELV_DTL_AREA IS '明細07EDI納品明細ｴﾘｱ';
COMMENT ON COLUMN C_S208D.D07_CUT_DIV IS '明細07EDI打切区分';
COMMENT ON COLUMN C_S208D.D07_UNIT_PRICE IS '明細07単価';
COMMENT ON COLUMN C_S208D.D07_DELV_AMT IS '明細07納入便金額';
COMMENT ON COLUMN C_S208D.D07_BUDGET_GROUP IS '明細07予算単位コード';
COMMENT ON COLUMN C_S208D.D07_BUDGET_GROUP_NAME IS '明細07予算単位名称';
COMMENT ON COLUMN C_S208D.D08_DTL_NO IS '明細08明細行No';
COMMENT ON COLUMN C_S208D.D08_ITEM IS '明細08EDI表示用品番';
COMMENT ON COLUMN C_S208D.D08_UNIF_NUM IS '明細08EDI背番号';
COMMENT ON COLUMN C_S208D.D08_DELV_REQ_NO IS '明細08EDI納入指示明細';
COMMENT ON COLUMN C_S208D.D08_ACM_QTY IS '明細08EDI収容数';
COMMENT ON COLUMN C_S208D.D08_BOX_QTY IS '明細08箱数';
COMMENT ON COLUMN C_S208D.D08_DELV_QTY IS '明細08EDI納入数';
COMMENT ON COLUMN C_S208D.D08_ITEM_NAME IS '明細08EDI品名';
COMMENT ON COLUMN C_S208D.D08_DELV_DTL_AREA IS '明細08EDI納品明細ｴﾘｱ';
COMMENT ON COLUMN C_S208D.D08_CUT_DIV IS '明細08EDI打切区分';
COMMENT ON COLUMN C_S208D.D08_UNIT_PRICE IS '明細08単価';
COMMENT ON COLUMN C_S208D.D08_DELV_AMT IS '明細08納入便金額';
COMMENT ON COLUMN C_S208D.D08_BUDGET_GROUP IS '明細08予算単位コード';
COMMENT ON COLUMN C_S208D.D08_BUDGET_GROUP_NAME IS '明細08予算単位名称';
COMMENT ON COLUMN C_S208D.D09_DTL_NO IS '明細09明細行No';
COMMENT ON COLUMN C_S208D.D09_ITEM IS '明細09EDI表示用品番';
COMMENT ON COLUMN C_S208D.D09_UNIF_NUM IS '明細09EDI背番号';
COMMENT ON COLUMN C_S208D.D09_DELV_REQ_NO IS '明細09EDI納入指示明細';
COMMENT ON COLUMN C_S208D.D09_ACM_QTY IS '明細09EDI収容数';
COMMENT ON COLUMN C_S208D.D09_BOX_QTY IS '明細09箱数';
COMMENT ON COLUMN C_S208D.D09_DELV_QTY IS '明細09EDI納入数';
COMMENT ON COLUMN C_S208D.D09_ITEM_NAME IS '明細09EDI品名';
COMMENT ON COLUMN C_S208D.D09_DELV_DTL_AREA IS '明細09EDI納品明細ｴﾘｱ';
COMMENT ON COLUMN C_S208D.D09_CUT_DIV IS '明細09EDI打切区分';
COMMENT ON COLUMN C_S208D.D09_UNIT_PRICE IS '明細09単価';
COMMENT ON COLUMN C_S208D.D09_DELV_AMT IS '明細09納入便金額';
COMMENT ON COLUMN C_S208D.D09_BUDGET_GROUP IS '明細09予算単位コード';
COMMENT ON COLUMN C_S208D.D09_BUDGET_GROUP_NAME IS '明細09予算単位名称';
COMMENT ON COLUMN C_S208D.D10_DTL_NO IS '明細10明細行No';
COMMENT ON COLUMN C_S208D.D10_ITEM IS '明細10EDI表示用品番';
COMMENT ON COLUMN C_S208D.D10_UNIF_NUM IS '明細10EDI背番号';
COMMENT ON COLUMN C_S208D.D10_DELV_REQ_NO IS '明細10EDI納入指示明細';
COMMENT ON COLUMN C_S208D.D10_ACM_QTY IS '明細10EDI収容数';
COMMENT ON COLUMN C_S208D.D10_BOX_QTY IS '明細10箱数';
COMMENT ON COLUMN C_S208D.D10_DELV_QTY IS '明細10EDI納入数';
COMMENT ON COLUMN C_S208D.D10_ITEM_NAME IS '明細10EDI品名';
COMMENT ON COLUMN C_S208D.D10_DELV_DTL_AREA IS '明細10EDI納品明細ｴﾘｱ';
COMMENT ON COLUMN C_S208D.D10_CUT_DIV IS '明細10EDI打切区分';
COMMENT ON COLUMN C_S208D.D10_UNIT_PRICE IS '明細10単価';
COMMENT ON COLUMN C_S208D.D10_DELV_AMT IS '明細10納入便金額';
COMMENT ON COLUMN C_S208D.D10_BUDGET_GROUP IS '明細10予算単位コード';
COMMENT ON COLUMN C_S208D.D10_BUDGET_GROUP_NAME IS '明細10予算単位名称';
COMMENT ON COLUMN C_S208D.BEF_ISSUE_DIV IS '前工程発行区分';
COMMENT ON COLUMN C_S208D.FREE_SPACE IS 'あき';
COMMENT ON COLUMN C_S208D.DELV_PRINT_FLG IS '納品書印刷フラグ';
COMMENT ON COLUMN C_S208D.DELV_PRINT_DATE IS '納品書印刷日';
COMMENT ON COLUMN C_S208D.DELV_REPRINT_DATE IS '納品書再印刷日';
COMMENT ON COLUMN C_S208D.ORDER_PRINT_FLG IS '注文書印刷フラグ';
COMMENT ON COLUMN C_S208D.ORDER_PRINT_DATE IS '注文書印刷日';
COMMENT ON COLUMN C_S208D.ORDER_REPRINT_DATE IS '注文書再印刷日';
COMMENT ON COLUMN C_S208D.USER_ALPHA1 IS 'ユーザ英字１';
COMMENT ON COLUMN C_S208D.USER_ALPHA2 IS 'ユーザ英字２';
COMMENT ON COLUMN C_S208D.USER_ALPHA3 IS 'ユーザ英字３';
COMMENT ON COLUMN C_S208D.USER_NUM1 IS 'ユーザ数字１';
COMMENT ON COLUMN C_S208D.USER_NUM2 IS 'ユーザ数字２';
COMMENT ON COLUMN C_S208D.USER_NUM3 IS 'ユーザ数字３';
COMMENT ON COLUMN C_S208D.USER_DATE IS 'ユーザ日付';
COMMENT ON COLUMN C_S208D.USER_TIME IS 'ユーザ時間';
COMMENT ON COLUMN C_S208D.LOCK_DATE IS 'タイムスタンプ日付';
COMMENT ON COLUMN C_S208D.LOCK_TIME IS 'タイムスタンプ時刻';
COMMENT ON COLUMN C_S208D.INSERT_DTM IS 'データ登録日時';
COMMENT ON COLUMN C_S208D.INSERT_PROGRAM IS 'データ登録元プログラム';
COMMENT ON COLUMN C_S208D.INSERT_ID IS 'データ登録元リソース';
COMMENT ON COLUMN C_S208D.UPDATE_DTM IS 'データ更新日時';
COMMENT ON COLUMN C_S208D.UPDATE_PROGRAM IS 'データ更新元プログラム';
COMMENT ON COLUMN C_S208D.UPDATE_ID IS 'データ更新元リソース';

--以下は「ALTER TABLE～(プライマリーキー追加）」文です。
ALTER TABLE C_S208D
    ADD CONSTRAINT PK_C_S208D PRIMARY KEY (CCN,ORDER_DELV_NO,VEN_OFFICE,DELV_DATE,DELV_NUM,PAGE_NO)
    USING INDEX
    PCTFREE 10
    TABLESPACE DATA1
    STORAGE ( INITIAL 256K NEXT 256K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

