using log4net.Appender;
using log4net.Core;

namespace Pevewap.Core.Appender
{
    /// <summary>
    /// コンソール出力
    /// </summary>
    public class ASPConcoleAppender : AppenderSkeleton
    {
        /// <summary>
        /// コンソール出力
        /// </summary>
        /// <param name="loggingEvent">ログイベント</param>
        protected override void Append(LoggingEvent loggingEvent)
        {
            System.Diagnostics.Debug.WriteLine(RenderLoggingEvent(loggingEvent));
        }
    }
}
