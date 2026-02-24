''' <summary>
''' トリミング用のピクチャーボックス
''' </summary>
''' <remarks></remarks>
Public Class PictureBoxTrimming : Inherits System.Windows.Forms.PictureBox

#Region "変数"

    Private _Message As String = String.Empty

    '関数
    Private myMath As New KLib.Util.MathUtil

    '画像ファイル名
    Private listFile As New List(Of String)
    Private oldFile As String = String.Empty 'フルパス
    Private newFile As String = String.Empty 'フルパス

    '画像ファイル
    Private listBmp As New List(Of Bitmap)
    Private oldBmp As Bitmap = Nothing
    Private newBmp As Bitmap = Nothing

    'トリミング範囲
    Private rectSrc As Rectangle 'integer型を扱う

    '貼り付け先
    Private rectDst As RectangleF

    '現在処理中の画像( 0からはじまる )
    Private nowNo As Integer

    'スケール(拡大・縮小)のデフォルト値
    Private nowScale As Single = 0.7F

    '設定
    Private _Ini As TrimmingIni

    'イメージエンコーダに関する情報
    Private ici As System.Drawing.Imaging.ImageCodecInfo

    '品質
    Private eps As New System.Drawing.Imaging.EncoderParameters(1)

    'ImageAttributesオブジェクト
    Private ia As New System.Drawing.Imaging.ImageAttributes()

    '入出力パス
    Private inputPath As String = TrimmingIni.ROOT_DIRECTORY & "本番画像"
    Private outputPath As String = TrimmingIni.ROOT_DIRECTORY & "作成画像"




    '▼範囲選択時
    'マウスダウン点
    Private dnP As Point
    'マウスアップ点
    Private upP As Point

    '▼範囲の変動時
    '開始点
    Private moveStartP As Point
    '終了点
    Private moveStopP As Point

    Public trimMode As New TrimMode

    Public trimCursor As New TrimCursor

    '高さ横幅の比率クラスを作成
    Public trimHiritsu As New TrimHiritsu

    'マウスでの選択範囲
    Public rectM As Rectangle 'integer型を扱う

#End Region

#Region "変数・プロパティ"

    Public WriteOnly Property P_ListFile() As List(Of String)
        Set(ByVal value As List(Of String))
            listFile = value
        End Set
    End Property

    Public WriteOnly Property P_ListBmp() As List(Of Bitmap)
        Set(ByVal value As List(Of Bitmap))
            listBmp = value
        End Set
    End Property

    '変動する際に線上をクリック可能にする範囲
    Private _seido As Integer = 2

    Public Property seido() As Integer
        Get
            Return _seido
        End Get

        Set(ByVal value As Integer)
            _seido = value
        End Set
    End Property

#End Region

#Region "コンストラクタ"

    Public Sub New()
        Me.AllowDrop = True

        'デシリアライズ
        LoadFromXml()
        'ImageAttributesオブジェクトの作成
        MakeImageAttributes()
        'イメージロード処理
        ImageLoad()

    End Sub

    'デシリアライズ
    'xmlファイルの読み込み
    Public Function LoadFromXml() As Boolean

        _Ini = New TrimmingIni

        Try
            Dim serializer As New System.Xml.Serialization.XmlSerializer(GetType(TrimmingIni))

            Using sr As New System.IO.StreamReader(TrimmingIni.ROOT_DIRECTORY & "ini\" & "Ini.xml")
                _Ini = CType(serializer.Deserialize(sr), TrimmingIni)
            End Using

            Me.trimHiritsu.SetNumber(_Ini.Hiritsu)

            Return True

        Catch ex As Exception
            'ファイルが無いと例外エラーが発生するが続行
            MessageBox.Show(ex.Message)
            Return False
        End Try

    End Function

    '半透明のImageAttributesオブジェクトの作成
    Private Sub MakeImageAttributes()

        Try
            'ColorMatrixオブジェクトの作成
            Dim cm As New System.Drawing.Imaging.ColorMatrix()
            'ColorMatrixの行列の値を変更して、アルファ値が0.5に変更されるようにする
            cm.Matrix00 = 1
            cm.Matrix11 = 1
            cm.Matrix22 = 1
            cm.Matrix33 = 0.5F
            cm.Matrix44 = 1

            'ImageAttributesオブジェクトの作成
            ia = New System.Drawing.Imaging.ImageAttributes()
            'ColorMatrixを設定する
            ia.SetColorMatrix(cm)

        Catch ex As Exception
            Throw New Exception("MakeImageAttributesでエラーが発生しました。", ex)
        End Try

    End Sub

    'イメージロード処理
    Private Sub ImageLoad()

        Try
            '現在画像ナンバーを初期化
            nowNo = 0

            listFile.Clear()

            Select Case _Ini.InputMethod

                Case TrimmingIni.E_InputMethod.FromFile
                    LoadFromFile()

                Case TrimmingIni.E_InputMethod.FromDB
                    'LoadFromDB()

            End Select

            If listFile.Count.Equals(0) Then
                _Message = "画像がロードされませんでした"
                My.Computer.Audio.PlaySystemSound(Media.SystemSounds.Hand)
                Exit Sub
            End If

            '画像変更時の処理
            ChangeImage()

            _Message = "画像がロードされました"

        Catch ex As Exception
            Throw New Exception("ImageLoadでエラーが発生しました。", ex)
        End Try

    End Sub

#End Region

    'シリアライズ
    'xmlファイルの出力
    Public Sub SaveToXml()

        Try
            Dim serializer As New System.Xml.Serialization.XmlSerializer(GetType(TrimmingIni))

            Dim iniFile As String = TrimmingIni.ROOT_DIRECTORY & "ini\" & "Ini.xml"

            Dim fas As System.IO.FileAttributes = System.IO.File.GetAttributes(iniFile)
            ' ファイル属性から読み取り専用を削除
            fas = fas And Not System.IO.FileAttributes.ReadOnly
            ' ファイル属性を設定
            System.IO.File.SetAttributes(iniFile, fas)

            Using sw As New System.IO.StreamWriter(iniFile, False)
                serializer.Serialize(sw, _Ini)
            End Using

        Catch ex As Exception
            Throw New Exception("SaveToXmlでエラーが発生しました。", ex)
        End Try

    End Sub

#Region "ロード①　ファイルより"
    Private Sub LoadFromFile()

        Try
            '処理する全てのファイル名を取得
            Dim files As String() = System.IO.Directory.GetFiles( _
                inputPath, "*.jp*", IO.SearchOption.TopDirectoryOnly)

            '処理する全てのファイル名をリストにセット
            For Each sImg As String In files
                listFile.Add(sImg)
            Next

        Catch ex As Exception
            Throw New Exception("LoadFromFileでエラーが発生しました。", ex)
        End Try

    End Sub
#End Region

#Region "画像変更時の処理"

    Private Sub ChangeImage()

        Try
            '画像ファイル名をセット
            oldFile = listFile(nowNo)
            newFile = outputPath & "\" & System.IO.Path.GetFileName(oldFile)

            'ビットマップファイルをセット
            If listBmp.Count = 0 Then
                oldBmp = New Bitmap(oldFile)
            Else
                oldBmp = listBmp(nowNo)
            End If

            '画像変更ボタンのenableをセット
            'SetBtnEnable()

            'トリミング範囲を設定
            ShowAutoTrimming()

            '注意　フォームロードメソッドで呼び出しても範囲選択が表示されない
            'ロード後にPictureBox1_Paintが呼ばれているので、再表示で消えてしまうと思われる
            'AfterPaint()

            '▼写真件数と現在ナンバー
            'Me.lblImgCount.Text = listFile.Count.ToString()
            'Me.lblNowNo.Text = (nowNo + 1).ToString()

            '▼ステータスバー
            ''ファイル名(短い)を表示
            'Me.staFileNm.Text = System.IO.Path.GetFileName(oldFile)
            ''ファイルサイズを表示
            'Me.staImgSize.Text = oldBmp.Height & " × " & oldBmp.Width

        Catch ex As Exception
            Throw New Exception("ChangeImageでエラーが発生しました。", ex)
        End Try

    End Sub

#End Region

#Region "トリミング範囲を指定"
    Private Sub ShowAutoTrimming()

        'Topから頭のてっぺんまで
        Dim newLen1 As Integer = CType(myMath.ToHalfAdjust(_Ini.PixelHeight * _Ini.RateUp / 100, 0), Integer)
        '頭
        Dim newLen2 As Integer = CType(myMath.ToHalfAdjust(_Ini.PixelHeight * _Ini.RateFace / 100, 0), Integer)
        '顎の先端からBottomまで
        Dim newLen3 As Integer = _Ini.PixelHeight - newLen1 - newLen2

        rectSrc.Y = _Ini.PixelTop
        rectSrc.Height = _Ini.PixelHeight
        rectSrc.Width = CType(myMath.ToHalfAdjust(rectSrc.Height * Me.trimHiritsu.Rate, 0), Integer)
        rectSrc.X = CType(myMath.ToHalfAdjust((oldBmp.Width - rectSrc.Width) / 2, 0), Integer)

        Me.DrawEnd()
        Me.DrawStart()
        Me.rectM = ScalingRectangle(rectSrc, nowScale)

        Me.trimMode.SetNumber(trimMode.eMode.selected)
        Me.Refresh()

    End Sub
#End Region

#Region "長方形を拡大・縮小して返す"
    'Rectangleの場合
    Private Overloads Function ScalingRectangle(ByVal rect As Rectangle, ByVal rate As Single) As Rectangle

        Dim r As Rectangle

        Try
            r.X = CType(myMath.ToHalfAdjust(rect.X * rate, 0), Integer)
            r.Y = CType(myMath.ToHalfAdjust(rect.Y * rate, 0), Integer)
            r.Width = CType(myMath.ToHalfAdjust(rect.Width * rate, 0), Integer)
            r.Height = CType(myMath.ToHalfAdjust(rect.Height * rate, 0), Integer)

        Catch ex As Exception
            '例外エラー発生時はそのまま返す
            Return rect
        End Try

        Return r

    End Function

    'RectangleFの場合
    Private Overloads Function ScalingRectangle(ByVal rect As RectangleF, ByVal rate As Single) As RectangleF

        Dim r As RectangleF

        Try
            r.X = CType(myMath.ToHalfAdjust(rect.X * rate, 0), Integer)
            r.Y = CType(myMath.ToHalfAdjust(rect.Y * rate, 0), Integer)
            r.Width = CType(myMath.ToHalfAdjust(rect.Width * rate, 0), Integer)
            r.Height = CType(myMath.ToHalfAdjust(rect.Height * rate, 0), Integer)

        Catch ex As Exception
            '例外エラー発生時はそのまま返す
            Return rect
        End Try

        Return r

    End Function

#End Region

    Private Sub PictureBox_Paint(ByVal sender As System.Object, ByVal e As System.Windows.Forms.PaintEventArgs) _
    Handles Me.Paint

        Try
            '画像がロードされて無ければ終了
            If oldBmp Is Nothing Then
                Exit Sub
            End If

            ''ワールド変換行列を単位行列にリセット
            e.Graphics.ResetTransform()
            'ワールド変換行列にスケーリング操作を適用し、?倍に拡大・縮小する
            '→e.Graphics全てに適用される
            e.Graphics.ScaleTransform(nowScale, nowScale)

            '▼Penオブジェクトの作成
            Dim trimPen As New Pen(Color.Red, 3)
            Dim facePen As New Pen(Color.Blue, 1)
            facePen.DashStyle = System.Drawing.Drawing2D.DashStyle.Dash

            Dim rectM_drow As Rectangle
            rectM_drow.X = CType(Me.rectM.X / nowScale, Integer)
            rectM_drow.Y = CType(Me.rectM.Y / nowScale, Integer)
            rectM_drow.Width = CType(Me.rectM.Width / nowScale, Integer)
            rectM_drow.Height = CType(Me.rectM.Height / nowScale, Integer)

            e.Graphics.DrawRectangle(trimPen, rectM_drow)
            e.Graphics.DrawImage(oldBmp, rectM_drow, rectM_drow, GraphicsUnit.Pixel)
            e.Graphics.DrawImage(oldBmp, New Rectangle(0, 0, oldBmp.Width, oldBmp.Height), 0, 0, oldBmp.Width, oldBmp.Height, GraphicsUnit.Pixel, ia)

            '▼顔の囲む長方形を描画する
            e.Graphics.DrawRectangle(facePen, GetFaceRectangle(rectM_drow))

            '▼中心を描画する
            'DirectCastはここでは使用できない
            Dim centerPen As New Pen(Color.Red, 2)
            Dim centerX As Integer = CType(myMath.ToHalfAdjust(rectM_drow.Width / 2, 0), Integer) + rectM_drow.X
            Dim centerY As Integer = CType(myMath.ToHalfAdjust(rectM_drow.Height / 2, 0), Integer) + rectM_drow.Y

            e.Graphics.DrawLine(centerPen, centerX - 5, centerY, centerX + 5, centerY)
            e.Graphics.DrawLine(centerPen, centerX, centerY - 5, centerX, centerY + 5)

            'リソースを開放する
            facePen.Dispose()
            trimPen.Dispose()
            centerPen.Dispose()

        Catch ex As Exception
            Util.MessageUtil.ShowExceptionMessaage(ex)
        End Try

    End Sub


#Region "顔の大きさの長方形を返す"

    Private Function GetFaceRectangle(ByVal argR As Rectangle) As Rectangle

        Try
            Dim r As Rectangle
            Dim len1 As Integer = CType(myMath.ToHalfAdjust(argR.Height * _Ini.RateUp / 100, 0), Integer)
            Dim len2 As Integer = CType(myMath.ToHalfAdjust(argR.Height * _Ini.RateFace / 100, 0), Integer)
            Dim len3 As Integer = argR.Height - len1 - len2

            r.X = argR.X + CType(myMath.ToHalfAdjust((argR.Width / 6), 0), Integer)
            r.Y = argR.Y + len1
            r.Width = CType(argR.Width / 3 * 2, Integer)
            r.Height = len2

            Return r

        Catch ex As Exception
            Throw New Exception("GetFaceRectangleでエラー", ex)
        End Try

    End Function

#End Region

#Region "ドラッグ・ドロップ"

    Private Sub PictureBox_DragEnter(ByVal sender As Object, _
                                 ByVal e As System.Windows.Forms.DragEventArgs) _
                                 Handles Me.DragEnter

        If (e.Data.GetDataPresent(DataFormats.FileDrop)) Then
            e.Effect = DragDropEffects.Copy
        Else
            e.Effect = DragDropEffects.None
        End If

    End Sub

    Private Sub PictureBox_DragDrop(ByVal sender As Object, _
                                    ByVal e As System.Windows.Forms.DragEventArgs) _
                                    Handles Me.DragDrop

        Try
            Dim strFileName As String() = CType(e.Data.GetData(DataFormats.FileDrop), String())
            Me.Image = System.Drawing.Image.FromFile(strFileName(0))

            Dim bmp As Bitmap = New Bitmap(strFileName(0))
            oldBmp = New Bitmap(strFileName(0))

        Catch ex As Exception
            Util.MessageUtil.ShowExceptionMessaage(ex)
        End Try

    End Sub

#End Region

#Region "マウス操作の処理"

    'マウスダウン
    Private Sub PictureBox_MouseDown(ByVal sender As System.Object, ByVal e As System.Windows.Forms.MouseEventArgs) _
    Handles Me.MouseDown

        trimCursor.SetPosition(e.X, e.Y, rectM, seido)
        'SetPosition(e.X, e.Y)

        Select Case trimMode.Number
            Case trimMode.eMode.notSelect

                DrawStart()

                dnP.X = e.X
                dnP.Y = e.Y

                rectM.X = e.X
                rectM.Y = e.Y

                trimMode.SetNumber(trimMode.eMode.selecting)
                'SetMode(trimMode.eMode.selecting)

            Case trimMode.eMode.selected

                Select Case trimCursor.Number

                    Case trimCursor.ePosition.inRect
                        trimMode.SetNumber(trimMode.eMode.move)
                        MoveStart()
                        moveStartP.X = e.X
                        moveStartP.Y = e.Y

                    Case trimCursor.ePosition.outRect
                        trimMode.SetNumber(trimMode.eMode.notSelect)
                        DrawEnd()
                        Me.Refresh()

                    Case trimCursor.ePosition.onLineTop
                        trimMode.SetNumber(trimMode.eMode.scale, trimMode.eScaleMode.top)
                        'SetMode(eScaleMode.top)
                        MoveStart()
                        moveStartP.X = e.X
                        moveStartP.Y = e.Y

                    Case trimCursor.ePosition.onLineRight
                        'trimMode.SetNumber(trimMode.eMode.scale)
                        trimMode.SetNumber(trimMode.eMode.scale, trimMode.eScaleMode.right)
                        'SetMode(eScaleMode.right)
                        MoveStart()
                        moveStartP.X = e.X
                        moveStartP.Y = e.Y

                    Case trimCursor.ePosition.onLineBottom
                        'trimMode.SetNumber(trimMode.eMode.scale)
                        trimMode.SetNumber(trimMode.eMode.scale, trimMode.eScaleMode.bottom)
                        'SetMode(eScaleMode.bottom)
                        MoveStart()
                        moveStartP.X = e.X
                        moveStartP.Y = e.Y

                    Case trimCursor.ePosition.onLineLeft
                        'trimMode.SetNumber(trimMode.eMode.scale)
                        trimMode.SetNumber(trimMode.eMode.scale, trimMode.eScaleMode.left)
                        'SetMode(eScaleMode.left)
                        MoveStart()
                        moveStartP.X = e.X
                        moveStartP.Y = e.Y

                    Case trimCursor.ePosition.onLineLeftTop
                        'trimMode.SetNumber(trimMode.eMode.scale)
                        trimMode.SetNumber(trimMode.eMode.scale, trimMode.eScaleMode.leftTop)
                        'SetMode(eScaleMode.leftTop)
                        MoveStart()
                        moveStartP.X = e.X
                        moveStartP.Y = e.Y

                    Case trimCursor.ePosition.onLineLeftBottom
                        'trimMode.SetNumber(trimMode.eMode.scale)
                        trimMode.SetNumber(trimMode.eMode.scale, trimMode.eScaleMode.leftBottom)
                        'SetMode(eScaleMode.leftBottom)
                        MoveStart()
                        moveStartP.X = e.X
                        moveStartP.Y = e.Y

                    Case trimCursor.ePosition.onLineRightTop
                        'trimMode.SetNumber(trimMode.eMode.scale)
                        trimMode.SetNumber(trimMode.eMode.scale, trimMode.eScaleMode.rightTop)
                        'SetMode(eScaleMode.rightTop)
                        MoveStart()
                        moveStartP.X = e.X
                        moveStartP.Y = e.Y

                    Case trimCursor.ePosition.onLineRightBottom
                        'trimMode.SetNumber(trimMode.eMode.scale)
                        trimMode.SetNumber(trimMode.eMode.scale, trimMode.eScaleMode.rightBottom)
                        'SetMode(eScaleMode.rightBottom)
                        MoveStart()
                        moveStartP.X = e.X
                        moveStartP.Y = e.Y

                End Select

        End Select

    End Sub

    'マウスアップ
    Private Sub PictureBox_MouseUp(ByVal sender As System.Object, ByVal e As System.Windows.Forms.MouseEventArgs) _
    Handles Me.MouseUp

        Select Case trimMode.Number
            Case trimMode.eMode.selecting

                upP.X = e.X
                upP.Y = e.Y

                '同じ位置でクリックしただけ
                If dnP.Equals(upP) Then
                    trimMode.SetNumber(trimMode.eMode.notSelect)
                    'SetMode(trimMode.eMode.notSelect)
                    DrawEnd()
                    Exit Sub

                End If

                '選択完了
                trimMode.SetNumber(trimMode.eMode.selected)
                'SetMode(trimMode.eMode.selected)

            Case trimMode.eMode.move, trimMode.eMode.scale
                '選択範囲の変動完了
                'SetMode(trimMode.eMode.selected)
                trimMode.SetNumber(trimMode.eMode.selected)
                MoveEnd()

        End Select

    End Sub

    'マウスムーブ
    Private Sub PictureBox_MouseMove(ByVal sender As System.Object, ByVal e As System.Windows.Forms.MouseEventArgs) _
    Handles Me.MouseMove

        trimCursor.SetPosition(e.X, e.Y, rectM, seido)

        Select Case trimMode.Number
            Case trimMode.eMode.selected

                Select Case trimCursor.Number
                    Case trimCursor.ePosition.inRect
                        Me.Cursor = Cursors.SizeAll
                    Case trimCursor.ePosition.outRect
                        Me.Cursor = Cursors.Default
                    Case trimCursor.ePosition.onLineTop
                        Me.Cursor = Cursors.SizeNS
                    Case trimCursor.ePosition.onLineRight
                        Me.Cursor = Cursors.SizeWE
                    Case trimCursor.ePosition.onLineBottom
                        Me.Cursor = Cursors.SizeNS
                    Case trimCursor.ePosition.onLineLeft
                        Me.Cursor = Cursors.SizeWE
                    Case trimCursor.ePosition.onLineLeftTop
                        Me.Cursor = Cursors.SizeNWSE
                    Case trimCursor.ePosition.onLineLeftBottom
                        Me.Cursor = Cursors.SizeNESW
                    Case trimCursor.ePosition.onLineRightTop
                        Me.Cursor = Cursors.SizeNESW
                    Case trimCursor.ePosition.onLineRightBottom
                        Me.Cursor = Cursors.SizeNWSE

                End Select

                Exit Sub

            Case trimMode.eMode.selecting

                Me.Refresh()

                upP.X = e.X
                upP.Y = e.Y

                Dim w As Integer = upP.X - dnP.X
                Dim h As Integer = upP.Y - dnP.Y

                Select Case trimHiritsu.Number

                    Case trimHiritsu.eHiritsu.Free '比率の設定なし

                        rectM.Width = Math.Abs(w)
                        rectM.Height = Math.Abs(h)


                    Case Else '比率の設定あり

                        If Math.Abs(w) > Math.Abs(h) Then
                            rectM.Width = CType(ToHalfAdjust(Math.Abs(h) * trimHiritsu.Rate, 0), Integer)
                            rectM.Height = Math.Abs(h)
                        Else
                            rectM.Width = Math.Abs(w)
                            rectM.Height = CType(ToHalfAdjust(Math.Abs(w) / trimHiritsu.Rate, 0), Integer)
                        End If

                End Select

                If w >= 0 And h < 0 Then     '右上方向へドラッグ
                    rectM.Y = dnP.Y - rectM.Height

                ElseIf w < 0 And h >= 0 Then '左下方向へドラッグ
                    rectM.X = dnP.X - rectM.Width

                ElseIf w < 0 And h < 0 Then  '左上方向へドラッグ
                    rectM.X = dnP.X - rectM.Width
                    rectM.Y = dnP.Y - rectM.Height

                End If

            Case trimMode.eMode.move
                Me.Refresh()

                moveStopP.X = e.X
                moveStopP.Y = e.Y

                Dim moveX As Integer = moveStopP.X - moveStartP.X
                Dim moveY As Integer = moveStopP.Y - moveStartP.Y

                rectM.Offset(moveX, moveY)

                moveStartP = moveStopP

            Case trimMode.eMode.scale
                Me.Refresh()

                moveStopP.X = e.X
                moveStopP.Y = e.Y

                Dim moveX As Integer = moveStopP.X - moveStartP.X
                Dim moveY As Integer = moveStopP.Y - moveStartP.Y

                Select Case trimMode.ScaleNumber

                    '線上
                    Case trimMode.eScaleMode.top

                        Select Case trimHiritsu.Number

                            Case trimHiritsu.eHiritsu.Free '比率の設定なし

                                rectM.Y = rectM.Y + moveY
                                rectM.Height = rectM.Height - moveY

                            Case Else '比率の設定あり

                                rectM.Y = rectM.Y + moveY
                                rectM.Height = rectM.Height - moveY

                                rectM.X = rectM.X + CType(ToHalfAdjust(moveY * trimHiritsu.Rate / 2, 0), Integer)
                                rectM.Width = CType(ToHalfAdjust(rectM.Height * trimHiritsu.Rate, 0), Integer)

                        End Select


                    Case trimMode.eScaleMode.right

                        Select Case trimHiritsu.Number

                            Case trimHiritsu.eHiritsu.Free '比率の設定なし

                                rectM.Width = rectM.Width + moveX

                            Case Else '比率の設定あり

                                rectM.Width = rectM.Width + moveX
                                rectM.Height = CType(ToHalfAdjust(rectM.Width / trimHiritsu.Rate, 0), Integer)
                                rectM.Y = rectM.Y - CType(ToHalfAdjust(moveX / trimHiritsu.Rate / 2, 0), Integer)

                        End Select

                    Case trimMode.eScaleMode.bottom

                        Select Case trimHiritsu.Number

                            Case trimHiritsu.eHiritsu.Free '比率の設定なし

                                rectM.Height = rectM.Height + moveY

                            Case Else '比率の設定あり

                                rectM.X = rectM.X - CType(ToHalfAdjust(moveY * trimHiritsu.Rate / 2, 0), Integer)

                                rectM.Height = rectM.Height + moveY

                                rectM.Width = CType(ToHalfAdjust(rectM.Height * trimHiritsu.Rate, 0), Integer)

                        End Select

                    Case trimMode.eScaleMode.left

                        Select Case trimHiritsu.Number

                            Case trimHiritsu.eHiritsu.Free '比率の設定なし

                                rectM.Width = rectM.Width - moveX
                                rectM.X = rectM.X + moveX

                            Case Else '比率の設定あり

                                rectM.X = rectM.X + moveX
                                rectM.Y = rectM.Y + CType(ToHalfAdjust(moveX / trimHiritsu.Rate / 2, 0), Integer)
                                rectM.Width = rectM.Width - moveX
                                rectM.Height = CType(ToHalfAdjust(rectM.Width / trimHiritsu.Rate, 0), Integer)

                        End Select


                        '角
                    Case trimMode.eScaleMode.leftTop
                        '左上
                        Select Case trimHiritsu.Number

                            Case trimHiritsu.eHiritsu.Free '比率の設定なし

                                rectM.X = rectM.X + moveX
                                rectM.Y = rectM.Y + moveY
                                rectM.Width = rectM.Width - moveX
                                rectM.Height = rectM.Height - moveY

                            Case Else '比率の設定あり
                                If Math.Abs(moveX) > Math.Abs(moveY) Then
                                    rectM.Y = rectM.Y + moveY
                                    rectM.X = rectM.X + CType(ToHalfAdjust(moveY * trimHiritsu.Rate, 0), Integer)
                                    rectM.Height = rectM.Height - moveY
                                    rectM.Width = CType(ToHalfAdjust(rectM.Height * trimHiritsu.Rate, 0), Integer)
                                Else
                                    rectM.X = rectM.X + moveX
                                    rectM.Y = rectM.Y + CType(ToHalfAdjust(moveX / trimHiritsu.Rate, 0), Integer)
                                    rectM.Width = rectM.Width - moveX
                                    rectM.Height = rectM.Height - CType(ToHalfAdjust(moveX / trimHiritsu.Rate, 0), Integer)
                                End If
                        End Select

                    Case trimMode.eScaleMode.leftBottom
                        '左下
                        Select Case trimHiritsu.Number

                            Case trimHiritsu.eHiritsu.Free '比率の設定なし

                                rectM.X = rectM.X + moveX
                                rectM.Width = rectM.Width - moveX
                                rectM.Height = rectM.Height + moveY

                            Case Else '比率の設定あり
                                If Math.Abs(moveX) > Math.Abs(moveY) Then
                                    rectM.X = rectM.X - CType(ToHalfAdjust(moveY * trimHiritsu.Rate, 0), Integer)
                                    rectM.Width = rectM.Width + CType(ToHalfAdjust(moveY * trimHiritsu.Rate, 0), Integer)
                                    rectM.Height = CType(ToHalfAdjust(rectM.Width / trimHiritsu.Rate, 0), Integer)
                                Else
                                    rectM.X = rectM.X + moveX
                                    rectM.Width = rectM.Width - moveX
                                    rectM.Height = CType(ToHalfAdjust(rectM.Width / trimHiritsu.Rate, 0), Integer)
                                End If
                        End Select

                    Case trimMode.eScaleMode.rightTop
                        '右上
                        Select Case trimHiritsu.Number

                            Case trimHiritsu.eHiritsu.Free '比率の設定なし

                                rectM.Y = rectM.Y + moveY
                                rectM.Width = rectM.Width + moveX
                                rectM.Height = rectM.Height - moveY

                            Case Else '比率の設定あり

                                If Math.Abs(moveX) > Math.Abs(moveY) Then
                                    rectM.Y = rectM.Y + moveY
                                    rectM.Height = rectM.Height - moveY
                                    rectM.Width = CType(ToHalfAdjust(rectM.Height * trimHiritsu.Rate, 0), Integer)
                                Else
                                    rectM.Y = rectM.Y - CType(ToHalfAdjust(moveX / trimHiritsu.Rate, 0), Integer)
                                    rectM.Height = rectM.Height + CType(ToHalfAdjust(moveX / trimHiritsu.Rate, 0), Integer)
                                    rectM.Width = CType(ToHalfAdjust(rectM.Height * trimHiritsu.Rate, 0), Integer)
                                End If

                        End Select

                    Case trimMode.eScaleMode.rightBottom
                        '右下
                        Select Case trimHiritsu.Number

                            Case trimHiritsu.eHiritsu.Free '比率の設定なし

                                rectM.Width = rectM.Width + moveX
                                rectM.Height = rectM.Height + moveY

                            Case Else '比率の設定あり

                                If Math.Abs(moveX) > Math.Abs(moveY) Then
                                    rectM.Height = rectM.Height + moveY
                                    rectM.Width = CType(ToHalfAdjust(rectM.Height * trimHiritsu.Rate, 0), Integer)
                                Else
                                    rectM.Width = rectM.Width + moveX
                                    rectM.Height = CType(ToHalfAdjust(rectM.Width / trimHiritsu.Rate, 0), Integer)
                                End If

                        End Select

                End Select

                moveStartP = moveStopP

        End Select

        Me.Refresh()

    End Sub

#End Region

#Region "描画"

    '描画を開始する
    Public Sub DrawStart()

        rectM = New Rectangle
        dnP = New Point
        upP = New Point

    End Sub

    '描画を終了する
    Public Sub DrawEnd()

        rectM = Nothing
        dnP = Nothing
        upP = Nothing

    End Sub

#End Region

#Region "変動"

    '変動を開始する
    Private Sub MoveStart()

        moveStartP = New Point
        moveStopP = New Point

    End Sub

    '変動を終了する
    Private Sub MoveEnd()

        moveStartP = Nothing
        moveStopP = Nothing

    End Sub

#End Region

#Region "関数　指定の位で四捨五入して返す"

    '小数部分なしで返す場合は iDigits = 0
    Private Function ToHalfAdjust(ByVal dValue As Double, ByVal iDigits As Integer) As Double

        Dim dCoef As Double = System.Math.Pow(10, iDigits)

        If dValue > 0 Then
            Return System.Math.Floor((dValue * dCoef) + 0.5) / dCoef
        Else
            Return System.Math.Ceiling((dValue * dCoef) - 0.5) / dCoef
        End If

    End Function
#End Region

End Class
