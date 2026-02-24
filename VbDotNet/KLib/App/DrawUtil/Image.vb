Namespace MyLib

    ''' <summary>
    ''' イメージを扱うクラス
    ''' </summary>
    ''' <remarks></remarks>
    Public Class Image

        ''' <summary>
        ''' MimeTypeで指定されたImageCodecInfoを探して返す
        ''' </summary>
        ''' <param name="mimeType"></param>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Public Function GetEncoderInfo(ByVal mimeType As String) _
                As System.Drawing.Imaging.ImageCodecInfo

            'GDI+ に組み込まれたイメージ エンコーダに関する情報をすべて取得
            Dim encs() As System.Drawing.Imaging.ImageCodecInfo = _
                System.Drawing.Imaging.ImageCodecInfo.GetImageEncoders()

            '指定されたMimeTypeを探して見つかれば返す
            Dim enc As System.Drawing.Imaging.ImageCodecInfo

            For Each enc In encs
                If enc.MimeType = mimeType Then
                    Return enc
                End If
            Next

            Return Nothing

        End Function

#Region " コントロールのイメージを取得する"

        <System.Runtime.InteropServices.DllImport("gdi32.dll")> _
        Private Shared Function BitBlt(ByVal hdcDest As IntPtr, _
            ByVal nXDest As Integer, ByVal nYDest As Integer, _
            ByVal nWidth As Integer, ByVal nHeight As Integer, _
            ByVal hdcSrc As IntPtr, _
            ByVal nXSrc As Integer, ByVal nYSrc As Integer, _
            ByVal dwRop As Integer) As Boolean
        End Function

        Private Const SRCCOPY As Integer = &HCC0020

        ''' <summary>
        ''' コントロールのイメージを取得する
        ''' </summary>
        ''' <param name="ctrl">キャプチャするコントロール</param>
        ''' <returns>取得できたイメージ</returns>
        ''' <remarks>
        ''' Win32 APIを使用した方法。
        ''' この方法では、Control.DrawToBitmapメソッドによる方法と違い、
        ''' キャプチャするフォームやコントロールが別のフォームなどで隠れていると、
        ''' 正常にキャプチャされません（画面で見たままの状態でキャプチャされます）。
        ''' </remarks>
        Public Function CaptureControl(ByVal ctrl As Control) As Bitmap
            Dim g As Graphics = ctrl.CreateGraphics()
            Dim img As New Bitmap(ctrl.ClientRectangle.Width, _
                ctrl.ClientRectangle.Height, g)
            Dim memg As Graphics = Graphics.FromImage(img)
            Dim dc1 As IntPtr = g.GetHdc()
            Dim dc2 As IntPtr = memg.GetHdc()
            BitBlt(dc2, 0, 0, img.Width, img.Height, dc1, 0, 0, SRCCOPY)
            g.ReleaseHdc(dc1)
            memg.ReleaseHdc(dc2)
            memg.Dispose()
            g.Dispose()
            Return img
        End Function




        <System.Runtime.InteropServices.DllImport("User32.dll")> _
        Private Shared Function PrintWindow(ByVal hwnd As IntPtr, _
            ByVal hDC As IntPtr, ByVal nFlags As Integer) As Boolean
        End Function

        ''' <summary>
        ''' コントロールのイメージを取得する
        ''' </summary>
        ''' <param name="ctrl">キャプチャするコントロール</param>
        ''' <returns>取得できたイメージ</returns>
        ''' <remarks>
        ''' Windows XP以上で使用可能。
        ''' PrintWindow関数を使っている。
        ''' この場合は、キャプチャするフォームやコントロールが別のフォームなどの隠れていても、きちんとキャプチャできます。
        ''' </remarks>
        Public Function CaptureControlXP(ByVal ctrl As Control) As Bitmap
            Dim img As New Bitmap(ctrl.Width, ctrl.Height)
            Dim memg As Graphics = Graphics.FromImage(img)
            Dim dc As IntPtr = memg.GetHdc()
            PrintWindow(ctrl.Handle, dc, 0)
            memg.ReleaseHdc(dc)
            memg.Dispose()
            Return img
        End Function




        ''' <summary>
        ''' コントロールのイメージを取得する
        ''' </summary>
        ''' <param name="ctrl">キャプチャするコントロール</param>
        ''' <returns>取得できたイメージ</returns>
        ''' <remarks>
        '''キャプチャするコントロールの上に別の（子コントロールでない）コントロールがかぶさっていたり、
        '''フォームが別のフォームの下にあったりしても、問題なくキャプチャされます。
        '''Visibleがfalseであるコントロールでも、キャプチャできます（ただし、TextBoxはだめ）。
        '''このメソッドでは、RichTextBoxでは正常にキャプチャできません
        '''（RichTextBoxが配置されているフォームをキャプチャしても、RichTextBoxは正常に描画されません）。
        '''WebBrowserクラスなどでも正常にキャプチャできないようです。
        '''また、大きなサイズの画像としてはキャプチャできません。
        ''' </remarks>
        Public Function CaptureControlDotNet(ByVal ctrl As Control) As Bitmap

            'コントロールの外観を描画するBitmapの作成
            Dim bmp As New Bitmap(ctrl.Width, ctrl.Height)
            'キャプチャする
            ctrl.DrawToBitmap(bmp, New Rectangle(0, 0, ctrl.Width, ctrl.Height))

            Return bmp

        End Function


#End Region

#Region " コントロールのイメージを印刷する"

        'イメージを保存する変数
        Private memoryImage As Bitmap

        ''' <summary>
        ''' イメージを印刷する
        ''' </summary>
        ''' <param name="img">印刷するイメージ</param>
        ''' <param name="pd">印刷のページ設定を規定値以外にしたい場合</param>
        ''' <remarks></remarks>
        Public Sub PrintImage(ByVal img As Bitmap, Optional ByVal pd As System.Drawing.Printing.PrintDocument = Nothing)

            'イメージを取得する
            memoryImage = img

            '印刷物
            Dim PrintDocument As System.Drawing.Printing.PrintDocument
            If pd Is Nothing Then
                PrintDocument = New System.Drawing.Printing.PrintDocument
            Else
                PrintDocument = pd
            End If
            AddHandler PrintDocument.PrintPage, AddressOf PrintDocument_PrintPage

            'フォームのイメージを印刷する
            PrintDocument.Print()

            '後始末
            memoryImage.Dispose()

        End Sub

        'PrintDocumentのPrintPageイベントハンドラ
        Private Sub PrintDocument_PrintPage(ByVal sender As Object, ByVal e As System.Drawing.Printing.PrintPageEventArgs)
            '画像を描画する
            e.Graphics.DrawImage(memoryImage, 0, 0)
            '次のページがないことを通知する
            e.HasMorePages = False
        End Sub

#End Region

    End Class

End Namespace
