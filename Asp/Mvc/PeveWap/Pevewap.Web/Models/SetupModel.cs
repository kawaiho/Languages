using Pevewap.Core.Models;
using System;
using System.Collections.Generic;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// 画面項目画面のMODEL
    /// </summary>
    public class SetupModel : BaseModel
    {

        #region プロパティ

        public Boolean UpdateFlg { get; set; }

        public string TargetScreenId { get; set; }

        public string Timestamp { get; set; }

        public List<ResultColumn> editColumns { get; set; }

        public L0101Model.L0101Result L0101 { get; set; }

        public L0103Model.L0103Result L0103 { get; set; }

        public L0202Model.L0202Result L0202 { get; set; }

        public L0203Model.L0203Result L0203 { get; set; }

        public L0204Model.L0204Result L0204 { get; set; }

        public L0301Model.L0301Result L0301 { get; set; }

        public L0302Model.L0302Result L0302 { get; set; }

        public L0401Model.L0401Result L0401 { get; set; }

        public L0402Model.L0402Result L0402 { get; set; }

        public L0403Model.L0403Result L0403 { get; set; }

        public L0404Model.L0404Result L0404 { get; set; }

        public L0405Model.L0405Result L0405 { get; set; }

        public L0501Model.L0501Result L0501 { get; set; }

        public L0502Model.L0502Result L0502 { get; set; }

        public L0503Model.L0503Result L0503 { get; set; }

        public L0901Model.L0901Result L0901 { get; set; }

        public L0902Model.L0902Result L0902 { get; set; }

        public L0903Model.L0903Result L0903 { get; set; }

        public L0904Model.L0904Result L0904 { get; set; }

        public L0905Model.L0905Result L0905 { get; set; }

        public L0906Model.L0906Result L0906 { get; set; }

        public L0907Model.L0907Result L0907 { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public SetupModel()
        {
            L0101 = new L0101Model.L0101Result();
            L0103 = new L0103Model.L0103Result();
            L0202 = new L0202Model.L0202Result();
            L0203 = new L0203Model.L0203Result();
            L0204 = new L0204Model.L0204Result();
            L0301 = new L0301Model.L0301Result();
            L0302 = new L0302Model.L0302Result();
            L0401 = new L0401Model.L0401Result();
            L0402 = new L0402Model.L0402Result();
            L0403 = new L0403Model.L0403Result();
            L0404 = new L0404Model.L0404Result();
            L0405 = new L0405Model.L0405Result();
            L0501 = new L0501Model.L0501Result();
            L0502 = new L0502Model.L0502Result();
            L0503 = new L0503Model.L0503Result();
            L0901 = new L0901Model.L0901Result();
            L0902 = new L0902Model.L0902Result();
            L0903 = new L0903Model.L0903Result();
            L0904 = new L0904Model.L0904Result();
            L0905 = new L0905Model.L0905Result();
            L0906 = new L0906Model.L0906Result();
            L0907 = new L0907Model.L0907Result();
        }

        #endregion

    }
}