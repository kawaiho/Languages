''' <summary>
''' トリミングのカーソルを扱うクラス
''' </summary>
''' <remarks></remarks>
Public Class TrimCursor

#Region "列挙型"

    ''' <summary>
    ''' マウスのポジションの列挙型
    ''' </summary>
    ''' <remarks></remarks>
    Public Enum ePosition
        onLineTop '長方形の上線の上
        onLineRight '長方形の右線の上
        onLineBottom '長方形の上線の上
        onLineLeft '長方形の左線の上

        onLineLeftTop '長方形の左上
        onLineLeftBottom '長方形の左下
        onLineRightTop '長方形の右上
        onLineRightBottom '長方形の右下

        inRect '長方形の中
        outRect '長方形の外
    End Enum

#End Region

#Region "変数・プロパティ"

    '現在のカーソル位置
    Private _Number As ePosition

    Public ReadOnly Property Number() As ePosition
        Get
            Return _Number
        End Get
    End Property

    '現在のカーソル位置の日本語名
    Private _Name As String = String.Empty

    Public ReadOnly Property Name() As String
        Get
            Return _Name
        End Get
    End Property

#End Region

    ''' <summary>
    ''' カーソル位置のセット
    ''' </summary>
    ''' <param name="x">カーソルのX座標</param>
    ''' <param name="y">カーソルのY座標</param>
    ''' <param name="rectM">長方形</param>
    ''' <param name="seido">精度</param>
    ''' <remarks></remarks>
    Public Sub SetPosition(ByVal x As Integer, ByVal y As Integer, ByVal rectM As Rectangle, ByVal seido As Integer)

        '左上
        If ( _
                (rectM.X - seido <= x And x <= rectM.X + seido) _
            And (rectM.Y - seido <= y And y <= rectM.Y + seido)) Then

            _Number = ePosition.onLineLeftTop
            _Name = "長方形の左上"

            Exit Sub
        End If

        '左下
        If ( _
                (rectM.X - seido <= x And x <= rectM.X + seido) _
            And (rectM.Y + rectM.Height - seido <= y And y <= rectM.Y + rectM.Height + seido)) Then

            _Number = ePosition.onLineLeftBottom
            _Name = "長方形の左下"

            Exit Sub
        End If

        '右上
        If ( _
                (rectM.X + rectM.Width - seido <= x And x <= rectM.X + rectM.Width + seido) _
            And (rectM.Y - seido <= y And y <= rectM.Y + seido)) Then

            _Number = ePosition.onLineRightTop
            _Name = "長方形の右上"

            Exit Sub
        End If

        '右下
        If ( _
                (rectM.X + rectM.Width - seido <= x And x <= rectM.X + rectM.Width + seido) _
            And (rectM.Y + rectM.Height - seido <= y And y <= rectM.Y + rectM.Height + seido)) Then

            _Number = ePosition.onLineRightBottom
            _Name = "長方形の右下"

            Exit Sub
        End If

        '左
        If ( _
                (rectM.X - seido <= x And x <= rectM.X + seido) _
            And (rectM.Y - seido <= y And y <= (rectM.Y + rectM.Height + seido))) Then

            _Number = ePosition.onLineLeft
            _Name = "長方形の左ライン上"

            Exit Sub
        End If

        '右
        If ((rectM.X + rectM.Width - seido <= x And x <= rectM.X + rectM.Width + seido) _
            And (rectM.Y - seido <= y And y <= rectM.Y + rectM.Height + seido)) Then

            _Number = ePosition.onLineRight
            _Name = "長方形の右ライン上"

            Exit Sub
        End If

        '上
        If ((rectM.X - seido <= x And x <= rectM.X + rectM.Width + seido) _
            And (rectM.Y - seido <= y And y <= rectM.Y + seido)) Then

            _Number = ePosition.onLineTop
            _Name = "長方形の上ライン上"

            Exit Sub
        End If

        '下
        If ((rectM.X - seido <= x And x <= rectM.X + rectM.Width + seido) _
            And (rectM.Y + rectM.Height - seido <= y And y <= rectM.Y + rectM.Height + seido)) Then

            _Number = ePosition.onLineBottom
            _Name = "長方形の下ライン上"

            Exit Sub
        End If

        If rectM.Contains(x, y) Then
            _Number = ePosition.inRect
            _Name = "選択範囲の中"

        Else
            _Number = ePosition.outRect
            _Name = "選択範囲の外"

        End If

    End Sub

End Class
