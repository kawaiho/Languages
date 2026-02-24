Public Class frmCopy

#Region "フォーム画面をキャプチャーして保存する"

    '■センドキーを利用
    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        ' ［Alt］キー＋［Print Screen］キーの送信
        SendKeys.SendWait("%{PRTSC}")

        ' クリップボードに格納された画像の取得
        Dim data As IDataObject = Clipboard.GetDataObject()

        If data.GetDataPresent(DataFormats.Bitmap) = True Then
            Dim bmp As Bitmap = CType(data.GetData(DataFormats.Bitmap), Bitmap)
            ' 取得した画像の保存
            bmp.Save("c:\screen.jpg", System.Drawing.Imaging.ImageFormat.Jpeg)
        End If

    End Sub

    '■.NET Framework 2.0以降で、Control.DrawToBitmapメソッドを使用する方法
    'キャプチャするコントロールの上に別の（子コントロールでない）コントロールがかぶさっていたり、
    'フォームが別のフォームの下にあったりしても、問題なくキャプチャされます。
    'Visibleがfalseであるコントロールでも、キャプチャできます（ただし、TextBoxはだめ）。
    'このメソッドでは、RichTextBoxでは正常にキャプチャできません
    '（RichTextBoxが配置されているフォームをキャプチャしても、RichTextBoxは正常に描画されません）。
    'WebBrowserクラスなどでも正常にキャプチャできないようです。
    'また、大きなサイズの画像としてはキャプチャできません。

    Private Sub Button2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button2.Click

        'コントロールの外観を描画するBitmapの作成
        Dim bmp As New Bitmap(Me.Width, Me.Height)
        'キャプチャする
        Me.DrawToBitmap(bmp, New Rectangle(0, 0, Me.Width, Me.Height))
        'ファイルに保存する
        bmp.Save("C:\test.png")
        '後始末
        bmp.Dispose()

    End Sub

    '■Win32 APIを使用した方法
    '以下に示すCaptureControlメソッドは、指定されたコントロールのクライアント領域をキャプチャして、
    'Bitmapオブジェクトとして返します。
    'この方法では、Control.DrawToBitmapメソッドによる方法と違い、
    'キャプチャするフォームやコントロールが別のフォームなどで隠れていると、
    '正常にキャプチャされません（画面で見たままの状態でキャプチャされます）。

    <System.Runtime.InteropServices.DllImport("gdi32.dll")> _
    Private Shared Function BitBlt(ByVal hdcDest As IntPtr, _
        ByVal nXDest As Integer, ByVal nYDest As Integer, _
        ByVal nWidth As Integer, ByVal nHeight As Integer, _
        ByVal hdcSrc As IntPtr, _
        ByVal nXSrc As Integer, ByVal nYSrc As Integer, _
        ByVal dwRop As Integer) As Boolean
    End Function

    Private Const SRCCOPY As Integer = &HCC0020

    'フォームのイメージを取得する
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

    Private Sub Button3_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button3.Click

        'コントロールの外観を描画するBitmapの作成
        Dim bmp As Bitmap = CaptureControl(Me)
        'キャプチャする
        bmp.Save("C:\test2.png")
        '後始末
        bmp.Dispose()

    End Sub




    '■PrintWindow関数
    'Windows XP以上であれば、PrintWindow関数を使ってキャプチャすることもできます。
    'この場合は、キャプチャするフォームやコントロールが別のフォームなどの隠れていても、きちんとキャプチャできます。

    <System.Runtime.InteropServices.DllImport("User32.dll")> _
    Private Shared Function PrintWindow(ByVal hwnd As IntPtr, _
        ByVal hDC As IntPtr, ByVal nFlags As Integer) As Boolean
    End Function

    ''' <summary>
    ''' コントロールのイメージを取得する
    ''' </summary>
    ''' <param name="ctrl">キャプチャするコントロール</param>
    ''' <returns>取得できたイメージ</returns>
    Public Function CaptureControl2(ByVal ctrl As Control) As Bitmap
        Dim img As New Bitmap(ctrl.Width, ctrl.Height)
        Dim memg As Graphics = Graphics.FromImage(img)
        Dim dc As IntPtr = memg.GetHdc()
        PrintWindow(ctrl.Handle, dc, 0)
        memg.ReleaseHdc(dc)
        memg.Dispose()
        Return img
    End Function

    Private Sub Button4_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button4.Click

        'コントロールの外観を描画するBitmapの作成
        Dim bmp As Bitmap = CaptureControl2(Me)
        'キャプチャする
        bmp.Save("C:\test3.png")
        '後始末
        bmp.Dispose()

    End Sub

#End Region

#Region "印刷する"

    Private Sub Button5_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button5.Click

        'PrintDocumentオブジェクトの作成
        Dim pd As New System.Drawing.Printing.PrintDocument
        'PrintPageイベントハンドラの追加
        AddHandler pd.PrintPage, AddressOf pd_PrintPage
        '印刷を開始する
        pd.Print()

    End Sub

    Private Sub pd_PrintPage(ByVal sender As Object, ByVal e As System.Drawing.Printing.PrintPageEventArgs)

        '画像を読み込む
        Dim img As System.Drawing.Image = System.Drawing.Image.FromFile("c:\test.png")
        '画像を描画する
        e.Graphics.DrawImage(img, e.MarginBounds)
        '次のページがないことを通知する
        e.HasMorePages = False
        '後始末をする
        img.Dispose()

    End Sub


    'フォームのイメージを保存する変数
    Private memoryImage As Bitmap

    ''' <summary>
    ''' フォームのイメージを印刷する
    ''' </summary>
    ''' <param name="frm">イメージを印刷するフォーム</param>
    Public Sub PrintForm(ByVal frm As Form)
        'フォームのイメージを取得する
        memoryImage = CaptureControl(frm)
        'フォームのイメージを印刷する
        Dim PrintDocument1 As New System.Drawing.Printing.PrintDocument
        AddHandler PrintDocument1.PrintPage, AddressOf PrintDocument1_PrintPage
        PrintDocument1.Print()
        memoryImage.Dispose()
    End Sub

    'PrintDocument1のPrintPageイベントハンドラ
    Private Sub PrintDocument1_PrintPage(ByVal sender As Object, ByVal e As System.Drawing.Printing.PrintPageEventArgs)
        e.Graphics.DrawImage(memoryImage, 0, 0)
    End Sub

    Private Sub Button6_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button6.Click
        PrintForm(Me)
    End Sub

#End Region

End Class