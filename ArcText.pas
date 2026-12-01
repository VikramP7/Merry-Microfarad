{ ArcText.pas  -  silkscreen text along arcs and inward spirals (Altium Designer DelphiScript)

  Based on Igor Emelyanoff's AltiumGuideTextByCircleScript.pas (2023), reworked for
  Merry Microfarad (TWNKL-100u).

  HOW TO USE
    1. In the PCB, Edit > Origin > Set and click the board centre (then CX = CY = 0 below).
    2. Make the PCB the active document, File > Run Script > Browse to this file,
       and pick one of the Place... procedures.
    3. Ctrl+Z undoes a run. Edit the values in the procedures at the bottom and re-run.

  ANGLES are in degrees, maths convention: 0 = right (+X), 90 = top, 180 = left, 270 = bottom.
  Text on eBottomOverlay is laid out "as seen from the back" and mirrored automatically.

  PROCEDURES YOU CAN RUN
    PlaceFrontTop        "Merry Microfarad" over the top of the front
    PlaceFrontBottom     "TWNKL-100u . 2026" under the bottom of the front
    PlaceBackRim         one parody line over the top of the back
    PlaceBackRimBottom   one parody line under the bottom of the back
    PlaceBackSpiral      all your lyrics, spiralling inward on the back, read from a .txt file
    PlaceBackSpiralInline  same, but with the lyrics typed into this script
}

Const
  DEG = 0.0174532925199433;          { pi / 180 }
  TWO_PI = 6.28318530717959;

  { board centre relative to the user origin, mm }
  CX = 0.0;
  CY = 0.0;

  { If text on the BOTTOM overlay comes out reversed/rotated the wrong way, flip this to -1.
    (Untested on hardware: run a 3-letter test such as 'ABC' first.) }
  MIRROR_ROT_SIGN = 1;

  { approx glyph width as a fraction of height; used to centre each letter on its slot }
  GLYPH_W = 0.70;

  { ---- spiral settings ---- }
  { Full path to your lyrics. One line of the song per line of the file. Blank lines are skipped. }
  LYRICS_FILE = 'C:\Users\Vikram\Documents\TWNKL\lyrics.txt';
  { What goes between lines of the song (and between the end and nothing). }
  LINE_SEP = ' ~ ';
  { Spiral shape relative to letter height, used by auto-fit and as the default:
      pitch along the spiral = SP_PITCH x height
      gap between rings      = SP_RING  x height (centre-to-centre of adjacent rings) }
  SP_PITCH = 0.85;
  SP_RING  = 1.45;
  { Smallest letter auto-fit is allowed to choose before it warns you (fab silkscreen min). }
  MIN_HEIGHT = 1.0;

Var
  GPlaced;                           { counter for the summary message }

Function NormDeg(A);
Begin
  While A < 0 Do A := A + 360;
  While A >= 360 Do A := A - 360;
  Result := A;
End;

{ Place one character centred on point (Px, Py) on its baseline, reading in direction RotDeg.
  Coordinates are mm relative to the board centre, as seen from the side the text is on. }
Procedure PlaceGlyph(Board, Ch, Px, Py, RotDeg, HeightMM, StrokeMM, Layer, UseTT, FontName);
Var
  TextObj, Ax, Ay, HalfW, Bottom;
Begin
  If (Ch = ' ') Or (Ch = '') Then Exit;

  Bottom := (Layer = eBottomOverlay);
  HalfW  := 0.5 * GLYPH_W * HeightMM;

  { Altium anchors text at its bottom-left corner: back off half a glyph along the reading direction }
  Ax := Px - HalfW * Cos(RotDeg * DEG);
  Ay := Py - HalfW * Sin(RotDeg * DEG);

  If Bottom Then
  Begin
    Ax := -Ax;
    RotDeg := MIRROR_ROT_SIGN * (-RotDeg);
  End;

  TextObj := PCBServer.PCBObjectFactory(eTextObject, eNoDimension, eCreate_Default);
  PCBServer.SendMessageToRobots(TextObj.I_ObjectAddress, c_Broadcast, PCBM_BeginModify, c_NoEventData);

  TextObj.Layer := Layer;
  If UseTT Then
  Begin
    TextObj.UseTTFonts := True;
    TextObj.FontName   := FontName;
  End;
  TextObj.Text       := Ch;
  TextObj.Size       := MMsToCoord(HeightMM);
  TextObj.Width      := MMsToCoord(StrokeMM);
  TextObj.MirrorFlag := Bottom;
  TextObj.Rotation   := NormDeg(RotDeg);
  TextObj.XLocation  := Board.XOrigin + MMsToCoord(CX + Ax);
  TextObj.YLocation  := Board.YOrigin + MMsToCoord(CY + Ay);

  Board.AddPCBObject(TextObj);
  PCBServer.SendMessageToRobots(TextObj.I_ObjectAddress, c_Broadcast, PCBM_EndModify, c_NoEventData);
  PCBServer.SendMessageToRobots(Board.I_ObjectAddress, c_Broadcast, PCBM_BoardRegisteration, TextObj.I_ObjectAddress);
  TextObj.Selected := True;
  GPlaced := GPlaced + 1;
End;

{ ================================================================================
  ARC TEXT
  ================================================================================ }
Procedure PlaceArcText(Text, RadiusMM, CentreDeg, HeightMM, StrokeMM, PitchMM,
                       Outside, Layer, UseTT, FontName);
Var
  Board, N, i, StepDeg, ThetaDeg, RotDeg;
Begin
  If PCBServer = Nil Then Exit;
  Board := PCBServer.GetCurrentPCBBoard;
  If Board = Nil Then Begin ShowMessage('Open the PCB document first.'); Exit; End;

  N := Length(Text);
  If N = 0 Then Exit;
  StepDeg := (PitchMM / RadiusMM) / DEG;

  Board.SelectedObjects_Clear;
  GPlaced := 0;
  PCBServer.PreProcess;

  For i := 0 To N - 1 Do
  Begin
    If Outside Then
    Begin
      ThetaDeg := CentreDeg + ((N - 1) / 2 - i) * StepDeg;   { left to right = clockwise }
      RotDeg   := ThetaDeg - 90;
    End
    Else
    Begin
      ThetaDeg := CentreDeg - ((N - 1) / 2 - i) * StepDeg;   { left to right = anticlockwise }
      RotDeg   := ThetaDeg + 90;
    End;
    PlaceGlyph(Board, Copy(Text, i + 1, 1),
               RadiusMM * Cos(ThetaDeg * DEG), RadiusMM * Sin(ThetaDeg * DEG),
               RotDeg, HeightMM, StrokeMM, Layer, UseTT, FontName);
  End;

  PCBServer.PostProcess;
  Board.ViewManager_FullUpdate;
End;

{ ================================================================================
  INWARD SPIRAL TEXT
  ================================================================================
  Archimedean spiral: starts at StartRadiusMM / StartDeg, reads clockwise with letter tops
  pointing outward, and moves inward by RingMM every full turn until InnerRadiusMM.

  HeightMM <= 0 means AUTO-FIT: the letter size is chosen so the whole text exactly fills the
  spiral between StartRadiusMM and InnerRadiusMM (pitch and ring gap follow SP_PITCH / SP_RING).
  Otherwise PitchMM and RingMM are used as given (pass 0 to use SP_PITCH / SP_RING x height).

  Usable length of the spiral ~ pi x (Rstart^2 - Rinner^2) / RingMM, so characters that fit
  ~ that / PitchMM. Anything that doesn't fit is reported, not placed.                         }
Procedure PlaceSpiralText(Text, StartRadiusMM, InnerRadiusMM, StartDeg, HeightMM, StrokeMM,
                          PitchMM, RingMM, Layer, UseTT, FontName);
Var
  Board, N, i, r, b, ThetaDeg, RotDeg, PsiDeg, dPhi, Capacity, Msg, Left;
Begin
  If PCBServer = Nil Then Exit;
  Board := PCBServer.GetCurrentPCBBoard;
  If Board = Nil Then Begin ShowMessage('Open the PCB document first.'); Exit; End;

  N := Length(Text);
  If N = 0 Then Exit;
  If InnerRadiusMM >= StartRadiusMM Then
  Begin
    ShowMessage('Inner radius must be smaller than start radius.');
    Exit;
  End;

  { auto-fit: N x (SP_PITCH h) = pi (R0^2 - Ri^2) / (SP_RING h)  ->  h^2 = ... }
  If HeightMM <= 0 Then
  Begin
    HeightMM := Sqrt(3.14159265358979 * (StartRadiusMM * StartRadiusMM - InnerRadiusMM * InnerRadiusMM)
                     / (SP_RING * SP_PITCH * N));
    PitchMM := 0;
    RingMM  := 0;
  End;
  If PitchMM <= 0 Then PitchMM := SP_PITCH * HeightMM;
  If RingMM  <= 0 Then RingMM  := SP_RING  * HeightMM;

  If HeightMM < MIN_HEIGHT Then
    If Not ConfirmNoYes('Letters would be ' + FormatFloat('0.00', HeightMM) +
                        ' mm tall, below the ' + FormatFloat('0.0', MIN_HEIGHT) +
                        ' mm silkscreen minimum. Place anyway?') Then Exit;

  b := RingMM / TWO_PI;              { radius lost per radian turned }
  r := StartRadiusMM;
  ThetaDeg := StartDeg;

  Board.SelectedObjects_Clear;
  GPlaced := 0;
  PCBServer.PreProcess;

  i := 0;
  While (i < N) And (r >= InnerRadiusMM) Do
  Begin
    { reading direction = clockwise tangent, tilted inward by the spiral's pitch angle }
    PsiDeg := ArcTan(b / r) / DEG;
    RotDeg := ThetaDeg - 90 - PsiDeg;

    PlaceGlyph(Board, Copy(Text, i + 1, 1),
               r * Cos(ThetaDeg * DEG), r * Sin(ThetaDeg * DEG),
               RotDeg, HeightMM, StrokeMM, Layer, UseTT, FontName);

    { step one pitch along the curve }
    dPhi := PitchMM / Sqrt(r * r + b * b);
    ThetaDeg := ThetaDeg - dPhi / DEG;
    r := r - b * dPhi;
    i := i + 1;
  End;

  PCBServer.PostProcess;
  Board.ViewManager_FullUpdate;

  Capacity := Trunc(3.14159265358979 * (StartRadiusMM * StartRadiusMM - InnerRadiusMM * InnerRadiusMM)
                    / RingMM / PitchMM);
  Left := N - i;
  Msg := 'Spiral: ' + IntToStr(i) + ' of ' + IntToStr(N) + ' characters placed (' +
         IntToStr(GPlaced) + ' text objects).' + Chr(13) + Chr(10) +
         'Height ' + FormatFloat('0.00', HeightMM) + ' mm, pitch ' + FormatFloat('0.00', PitchMM) +
         ' mm, ring spacing ' + FormatFloat('0.00', RingMM) + ' mm, ~' +
         FormatFloat('0.0', (StartDeg - ThetaDeg) / 360) + ' turns, ended at r = ' +
         FormatFloat('0.0', r) + ' mm.' + Chr(13) + Chr(10) +
         'Capacity at this size ~' + IntToStr(Capacity) + ' characters.';
  If Left > 0 Then
    Msg := Msg + Chr(13) + Chr(10) + IntToStr(Left) +
           ' characters did NOT fit - use auto-fit (height 0), a smaller height, or a smaller inner radius.';
  ShowMessage(Msg);
End;

{ Read the lyrics file into one string, lines joined with LINE_SEP }
Function LoadLyrics(FileName);
Var
  SL, i, Line, S;
Begin
  Result := '';
  If Not FileExists(FileName) Then
  Begin
    ShowMessage('Lyrics file not found:' + Chr(13) + Chr(10) + FileName + Chr(13) + Chr(10) +
                'Set LYRICS_FILE at the top of the script.');
    Exit;
  End;
  SL := TStringList.Create;
  Try
    SL.LoadFromFile(FileName);
    S := '';
    For i := 0 To SL.Count - 1 Do
    Begin
      Line := Trim(SL.Strings[i]);
      If Line <> '' Then
      Begin
        If S <> '' Then S := S + LINE_SEP;
        S := S + Line;
      End;
    End;
  Finally
    SL.Free;
  End;
  Result := S + LINE_SEP;            { trailing separator so the spiral ends on a flourish }
End;

{ ================================================================================
  THE STRINGS FOR THE ORNAMENT  -  edit these, then File > Run Script > pick one
  ================================================================================

  ARC calls have 10 values, in this order:

    PlaceArcText( 'Text',   Radius, Centre, Height, Stroke, Pitch, Outside, Layer,  TrueType, 'Font' );
                    |         |       |       |       |       |       |       |        |         |
                    |         |       |       |       |       |       |       |        |         +- font name (only used if TrueType = True)
                    |         |       |       |       |       |       |       |        +- True = Windows font, False = Altium stroke font
                    |         |       |       |       |       |       |       +- eTopOverlay (front) or eBottomOverlay (back, auto-mirrored)
                    |         |       |       |       |       |       +- True  = over the top, reads clockwise, letter tops point OUT
                    |         |       |       |       |       |          False = under the bottom, reads anticlockwise, tops point IN
                    |         |       |       |       |       +- mm between letters along the arc (start at ~0.85 x Height)
                    |         |       |       |       +- mm line width, stroke font only (keep >= 0.15)
                    |         |       |       +- mm letter height (keep >= 1.0; 1.5-2.5 looks good)
                    |         |       +- degrees where the MIDDLE of the text sits: 90 = top, 270 = bottom,
                    |         |          0 = right, 180 = left (e.g. 60 = upper right)
                    |         +- mm from board centre to the text baseline
                    |            (Outside=True: letters sit OUTSIDE this circle; False: INSIDE it)
                    +- the words, in single quotes. Chr(181) = micro sign, Chr(183) = middle dot.
                       Join pieces with +. A ' inside the text is written twice: 'Santa''s'

  Rough guide to how much arc a string takes:
      degrees spanned = 57.3 x (number of characters x Pitch) / Radius
  Over ~170 degrees the ends start running round the side - shrink Height/Pitch or split the line.

  SPIRAL calls have 11 values, in this order:

    PlaceSpiralText( Text, StartR, InnerR, StartDeg, Height, Stroke, Pitch, Ring, Layer, TrueType, 'Font' );
                       |      |       |        |        |       |      |      |
                       |      |       |        |        |       |      |      +- mm between rings, centre to centre
                       |      |       |        |        |       |      |         (0 = SP_RING x Height; must be > Height or rings overlap)
                       |      |       |        |        |       |      +- mm between letters (0 = SP_PITCH x Height)
                       |      |       |        |        |       +- mm line width, stroke font only
                       |      |       |        |        +- mm letter height; 0 = AUTO-FIT the whole text
                       |      |       |        |           (Pitch and Ring are then ignored)
                       |      |       |        +- degrees where the first letter sits (90 = top)
                       |      |       +- mm radius where the spiral must stop (leave room for a centre motif)
                       |      +- mm radius of the outermost ring's baseline (letters sit outside it)
                       +- the lyrics (LoadLyrics(LYRICS_FILE), or a string in quotes)
}

{ Front, over the top:  "Merry Microfarad" }
Procedure PlaceFrontTop;
Begin
  PlaceArcText('Merry Microfarad',  { text }
               30.0,                { radius mm }
               90,                  { centred at the top }
               2.2,                 { height mm }
               0.20,                { stroke mm }
               1.9,                 { letter pitch mm }
               True,                { over the top, reads clockwise }
               eTopOverlay,         { front silkscreen }
               False,               { stroke font }
               'Arial');            { (font ignored for stroke) }
End;

{ Front, under the bottom:  "TWNKL-100u . 2026" with a real micro sign and middle dot }
Procedure PlaceFrontBottom;
Begin
  PlaceArcText('TWNKL-100' + Chr(181) + ' ' + Chr(183) + ' 2026',
               32.2,                { radius mm (letters sit inside this) }
               270,                 { centred at the bottom }
               2.0,                 { height mm }
               0.20,                { stroke mm (ignored for TrueType) }
               1.7,                 { letter pitch mm }
               False,               { under the bottom, reads anticlockwise }
               eTopOverlay,         { front silkscreen }
               True,                { TrueType, needed for the micro sign }
               'Arial');            { font }
End;

{ Back, around the top of the rim (bottom overlay, mirrored automatically) }
Procedure PlaceBackRim;
Begin
  PlaceArcText('SILENT NIGHT, HOLY NIGHT, LOW QUIESCENT CURRENT',
               35.0, 90, 1.6, 0.18, 1.45,
               True, eBottomOverlay, False, 'Arial');
End;

{ Back, under the bottom of the rim: second line of the parody }
Procedure PlaceBackRimBottom;
Begin
  PlaceArcText('ALL IS CALM, ALL IS BRIGHT',
               37.0, 270, 1.6, 0.18, 1.45,
               False, eBottomOverlay, False, 'Arial');
End;

{ Back, ALL the lyrics spiralling inward from the rim, read from LYRICS_FILE, auto-sized }
Procedure PlaceBackSpiral;
Var
  T;
Begin
  T := LoadLyrics(LYRICS_FILE);
  If T = '' Then Exit;
  PlaceSpiralText(T,
                  36.5,             { start radius mm (outer ring) }
                  8.0,              { stop at this radius mm (centre left free) }
                  90,               { first letter at the top }
                  0,                { height 0 = auto-fit everything }
                  0.15,             { stroke mm }
                  0, 0,             { pitch, ring: automatic }
                  eBottomOverlay,   { back silkscreen }
                  False, 'Arial');  { stroke font }
End;

{ Same, but with the lyrics typed in here instead of a file.
  Keep each quoted piece under ~250 characters and join pieces with + }
Procedure PlaceBackSpiralInline;
Var
  T;
Begin
  T := 'TWNKL the red lit ornament Had a very shiny LED ' +
       'and if you ever saw it You wouldn''t need a battery ' +
       'all of the other farads Used to laugh and call him names ' +
       'They wouldn''t let poor TWNKL Join in any solar games ' +
       'Then one foggy Christmas Eve Vikram came to say ' +
       'TWNKL with your FET so bright Won''t you light my room tonight ' +
       'Then all the other Farads loved him As they flashed their LEDs ' +
       'TWNKL the red lit ornament You''ll go down in hysteresis';
  PlaceSpiralText(T, 36.5, 8.0, 150, 0, 0.15, 0, 0, eBottomOverlay, False, 'Arial');
End;

{
'TWNLK THE RED LIT ORNAMENT HAD A VERY SHINY LED ' +
       'AND IF YOU EVER SAW IT YOU WOULDN''T NEED A BATTERY ' +
       'ALL OF THE OTHER FARADS USED TO LAUGH AND CALL HIM NAMES ' +
       'THEY WOULDN''T LET POOR TWNLK JOIN IN ANY SOLAR GAMES ' +
       'THEN ONE FOGGY CHRISMAS EVE VIKRAM CAME TO SAY ' +
       'TWNKL WITH YOUR FET SO BRIGHT WON''T YOU LIGHT MY ROOM TONIGHT' +
       'THEN ALL THE OTHER FARADS LOVED HIM AS THEY FLASHED THEIR LEDS ' +
       'TWNKL THE RED LIT ORNAMENT YOU''LL GO DOWN IN HYSTERESIS';
}
