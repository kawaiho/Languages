using Pevewap.Core.Models;
using System.Collections.Generic;
using System.Data;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// ユーザ検索画面モデル
    /// </summary>
    public class L0906Model : BaseModel
    {

        #region プロパティ

        /// <summary>
        /// 検索条件
        /// </summary>
        public L0906Query Query { get; set; }

        /// <summary>
        /// 検索結果
        /// </summary>
        public L0906Result Result { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public L0906Model()
        {
            this.Query = new L0906Query();
            this.Result = new L0906Result();
            base.HeaderType = Core.Models.BaseModel.HEADER_TYPE.DialogList;
        }

        #endregion

        #region クラス

        /// <summary>
        /// 検索条件・登録項目
        /// </summary>
        public class L0906Query : QueryModel
        {

            #region プロパティ

            /// <summary>
            /// 選択項目：ユーザID
            /// </summary>
            public string O_MBR_UID { get; set; }

            /// <summary>
            /// 選択項目：ユーザコード
            /// </summary>
            public string O_MBR_CODE { get; set; }

            /// <summary>
            /// 選択項目：ユーザ名
            /// </summary>
            public string O_MBR_NAME { get; set; }

            /// <summary>
            /// 選択項目：部門コード
            /// </summary>
            public string O_DEP_CODE { get; set; }

            /// <summary>
            /// 選択項目：部門名
            /// </summary>
            public string O_DEP_NAME { get; set; }

            /// <summary>
            /// 遷移先画面ID
            /// </summary>
            public string REDIRECT_SCREEN_ID { get; set; }

            /// <summary>
            /// 遷移元コントロール
            /// </summary>
            public string REDIRECT_SRC { get; set; }

            /// <summary>
            /// 選択値
            /// </summary>
            public string VALUE { get; set; }

            /// <summary>
            /// ユーザコード
            /// </summary>
            public string MBR_CODE { get; set; }

            /// <summary>
            /// ユーザコード検索方法
            /// </summary>
            public string MBR_CODE_SRCH_METHOD { get; set; }

            /// <summary>
            /// ユーザ名称
            /// </summary>
            public string MBR_NAME { get; set; }

            /// <summary>
            /// ユーザ名称検索方法
            /// </summary>
            public string MBR_NAME_SRCH_METHOD { get; set; }

            /// <summary>
            /// 部門コード
            /// </summary>
            public string DEP_CODE { get; set; }

            /// <summary>
            /// 部門名称
            /// </summary>
            public string DEP_NAME { get; set; }

            #endregion

        }

        /// <summary>
        /// 検索結果
        /// </summary>
        public class L0906Result : GridModel
        {

            #region プロパティ

            /// <summary>
            /// ユーザID
            /// [V_US_MEMBER_M_A.MBR_UID]
            /// </summary>
            public ResultColumn VM_MBR_UID { get; set; }

            /// <summary>
            /// ユーザコード
            /// [V_US_MEMBER_M_A.MBR_CODE]
            /// </summary>
            public ResultColumn VM_MBR_CODE { get; set; }
            
            /// <summary>
            /// ユーザ名称
            /// [V_US_MEMBER_M_A.MBR_NAME]
            /// </summary>
            public ResultColumn VM_MBR_NAME { get; set; }
            
            /// <summary>
            /// 部門ID
            /// [V_US_DEPARTMENT_M_A.DEP_UID]
            /// </summary>
            public ResultColumn VD_DEP_UID { get; set; }
            
            /// <summary>
            /// 部門コード
            /// [V_US_DEPARTMENT_M_A.DEP_CODE]
            /// </summary>
            public ResultColumn VD_DEP_CODE { get; set; }
            
            /// <summary>
            /// 部門名称
            /// [V_US_DEPARTMENT_M_A.DEP_NAME]
            /// </summary>
            public ResultColumn VD_DEP_NAME { get; set; }
            
            /// <summary>
            /// 役職ID
            /// [V_US_POST_M.POST_UID]
            /// </summary>
            public ResultColumn VP_POST_UID { get; set; }
            
            /// <summary>
            /// 役職コード
            /// [V_US_POST_M.POST_CODE]
            /// </summary>
            public ResultColumn VP_POST_CODE { get; set; }
            
            /// <summary>
            /// 役職名称
            /// [V_US_POST_M.POST_NAME]
            /// </summary>
            public ResultColumn VP_POST_NAME { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0906Result()
            {
                //データテーブルを初期化
                Table = new DataTable();
                //カラムリストを初期化
                initResultColumns();
                this.VM_MBR_UID.Title = "ユーザID";
                this.VM_MBR_CODE.Title = "ユーザコード";
                this.VM_MBR_NAME.Title = "ユーザ名称";
                this.VD_DEP_UID.Title = "部門ID";
                this.VD_DEP_CODE.Title = "部門コード";
                this.VD_DEP_NAME.Title = "部門名称";
                this.VP_POST_UID.Title = "役職ID";
                this.VP_POST_CODE.Title = "役職コード";
                this.VP_POST_NAME.Title = "役職名称";
                // 列の非表示
                this.VM_MBR_UID.Visible = false;
                this.VD_DEP_UID.Visible = false;
                this.VP_POST_UID.Visible = false;
                //項目選択対象外
                this.VM_MBR_UID.VisibleForSetUp = false;
                this.VD_DEP_UID.VisibleForSetUp = false;
                this.VP_POST_UID.VisibleForSetUp = false;
                //列の表示位置を設定
                this.VM_MBR_UID.Align = ResultColumn.ALIGN.CENTER;
                this.VM_MBR_CODE.Align = ResultColumn.ALIGN.CENTER;
                this.VD_DEP_UID.Align = ResultColumn.ALIGN.CENTER;
                this.VD_DEP_CODE.Align = ResultColumn.ALIGN.CENTER;
                this.VP_POST_UID.Align = ResultColumn.ALIGN.CENTER;
                this.VP_POST_CODE.Align = ResultColumn.ALIGN.CENTER;
                //列幅設定850
                this.VM_MBR_UID.Width = 70;
                this.VM_MBR_CODE.Width = 70;
                this.VM_MBR_NAME.Width = 140;
                this.VD_DEP_UID.Width = 70;
                this.VD_DEP_CODE.Width = 70;
                this.VD_DEP_NAME.Width = 160;
                this.VP_POST_UID.Width = 70;
                this.VP_POST_CODE.Width = 70;
                this.VP_POST_NAME.Width = 120;
                //ソートキーの設定
                this.VM_MBR_CODE.SorkKey = "VM_MBR_CODE";
                this.VM_MBR_NAME.SorkKey = "VM_MBR_NAME";
                this.VD_DEP_CODE.SorkKey = "VD_DEP_CODE";
                this.VP_POST_CODE.SorkKey = "VP_POST_CODE";
            }

            #endregion

            #region メソッド

            /// <summary>
            /// カラムモデルをリストで返却する
            /// </summary>
            /// <returns></returns>
            public override List<ResultColumn> GetColumnList()
            {
                // ※プロパティの定義したResultColumnをリスト化する。明示的に配列順序を設定する場合は独自のリストを返却してください。
                return base.GetColumnList();
            }

            #endregion

        }

        #endregion

    }
}