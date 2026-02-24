using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;

namespace Tisviz.Core.Util
{
    public class FileUtil
    {
        /// <summary>
        /// 指定したファイルのMIME-TYPEを取得して返す。
        /// </summary>
        /// <param name="extension">ドット付きのファイル拡張子(.txtなど)</param>
        /// <returns>MIME-TYPE</returns>
        public static string GetMimeTypeByExtension(string extension)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            const string defaultType = "application/octet-stream";

            // windowsのレジストリ設定に登録済みの拡張子のエントリを取得
            var key = Microsoft.Win32.Registry.ClassesRoot.OpenSubKey(extension);

            if (key == null)
            {
                LogUtil.WriteEndMethod();       //メソッド終了

                return defaultType;
            }

            var mimeType = key.GetValue("Content Type");

            if (mimeType == null)
            {
                LogUtil.WriteEndMethod();       //メソッド終了

                return defaultType;
            }
            else
            {
                LogUtil.WriteEndMethod();       //メソッド終了

                return (string)mimeType;
            }
        }
    }
}
