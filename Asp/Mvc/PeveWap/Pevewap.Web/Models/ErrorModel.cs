using Pevewap.Core.Models;

namespace Pevewap.Web.Models
{

    #region 定数

    /// <summary>
    /// 呼出元画面の種類
    /// </summary>
    public enum RequestWindowType
    {
        Main,
        Sub
    }

    /// <summary>
    /// エラー種別
    /// </summary>
    public enum ErrorType
    {
        SystemError,
        Timeout
    }

    #endregion

    /// <summary>
    /// エラー画面MODEL
    /// </summary>
    public class ErrorModel : BaseModel
    {

        #region プロパティ

        public string ErrorMessage { get; set; }

        public string ErrorDetail { get; set; }

        public string StackTrace { get; set; }

        public RequestWindowType RequestWindowType { get; set; }

        public ErrorType ErrorType { get; set; }

        #endregion

    }

}