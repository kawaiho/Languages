namespace Pevewap.Core.Util
{
    /// <summary>
    /// ファイル操作用ユーティリティ
    /// </summary>
    public class FileUtil
    {

        /// <summary>
        /// 指定したファイルのMIME-TYPEを取得して返す。
        /// </summary>
        /// <param name="extension">ドット付きのファイル拡張子(.txtなど)</param>
        /// <returns>MIME-TYPE</returns>
        public static string GetMimeTypeByExtension(string extension)
        {
            const string defaultType = "application/octet-stream";
            LogUtil.MethodStart();
            // windowsのレジストリ設定に登録済みの拡張子のエントリを取得
            var key = Microsoft.Win32.Registry.ClassesRoot.OpenSubKey(extension);
            if (key == null)
            {
                LogUtil.MethodExit();
                return defaultType;
            }
            var mimeType = key.GetValue("Content Type");
            if (mimeType == null)
            {
                LogUtil.MethodExit();
                return defaultType;
            }
            else
            {
                LogUtil.MethodExit();
                return (string)mimeType;
            }
        }

    }
}