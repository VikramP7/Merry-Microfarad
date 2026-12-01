{ ArcText.pas  -  place silkscreen text along a circular arc (Altium Designer DelphiScript)

  Based on Igor Emelyanoff's AltiumGuideTextByCircleScript.pas (2023), reworked for
  Merry Microfarad (TWNKL-100u):
    - Top/Bottom Overlay instead of Mechanical 6
    - coordinates in mm, relative to the board's user origin (not Altium's absolute origin)
    - text spans an arc centred on an angle you choose, instead of being spread round 360 deg
    - "outside" mode (top of the board, reads clockwise, letter tops point outward) and
      "inside" mode (bottom of the board, reads anticlockwise, letter tops point inward),
      so text on both arcs reads left-to-right and upright
    - spaces advance but create no object; every placed letter is left selected so you can
      nudge the whole word as a group
    - exact pi, rotation normalised to 0..360

  HOW TO USE
    1. In the PCB, Edit > Origin > Set and click the board centre (then CX = CY = 0 below).
    2. File > Open the .pas, or add it to a script project; with the PCB as the active document,
       File > Run Script (or DXP > Run Script) and pick one of the Place... procedures.
    3. Ctrl+Z undoes a run. Edit the constants / calls at the bottom and re-run to tweak.

  ANGLES are in degrees, maths convention: 0 = right (+X), 90 = top, 180 = left, 270 = bottom.
  RADIUS is the radius of the text BASELINE:
    outside mode -> baseline is the inner edge of the text, letters grow outward  (R .. R+h)
    inside  mode -> baseline is the outer edge of the text, letters grow inward   (R-h .. R)
}

Const
  DEG = 0.0174532925199433;          { pi / 180 }

  { board centre relative to the user origin, mm }
  CX = 0.0;
  CY = 0.0;

  { If text on the BOTTOM overlay comes out reversed/rotated the wrong way, flip this to -1.
    (Untested on hardware: run a 3-letter test such as 'ABC' first.) }
  MIRROR_ROT_SIGN = 1;

Function NormDeg(A);
Begin
  While A < 0 Do A := A + 360;
  While A >= 360 Do A := A - 360;
  Result := A;
End;

{ Text        : string to place (use Chr(181) for the micro sign, Chr(183) for a middle dot)
  RadiusMM    : baseline radius
  CentreDeg   : angle of the middle of the string (90 = top, 270 = bottom)
  HeightMM    : text height
  StrokeMM    : stroke width (stroke font only; >= 0.15 mm for most fabs)
  PitchMM     : letter-to-letter spacing measured along the baseline arc (~0.8-0.95 x height)
  Outside     : True  = reads clockwise over the top, tops outward
                False = reads anticlockwise under the bottom, tops inward
  Layer       : eTopOverlay or eBottomOverlay
  UseTT       : True = TrueType font (needed for characters like the micro sign), False = stroke
  FontName    : TrueType font name, ignored when UseTT = False                                  }
Procedure PlaceArcText(Text, RadiusMM, CentreDeg, HeightMM, StrokeMM, PitchMM,
                       Outside, Layer, UseTT, FontName);
Var
  Board, TextObj;
  N, i;
  StepDeg, ThetaDeg, RotDeg, Ch;
  Px, Py, Ax, Ay, HalfW;
  Bottom;
Begin
  If PCBServer = Nil Then Exit;
  Board := PCBServer.GetCurrentPCBBoard;
  If Board = Nil Then Begin ShowMessage('Open the PCB document first.'); Exit; End;

  N := Length(Text);
  If N = 0 Then Exit;

  Bottom  := (Layer = eBottomOverlay);
  StepDeg := (PitchMM / RadiusMM) / DEG;   { angular pitch }
  HalfW   := 0.5 * 0.70 * HeightMM;        { approx half glyph width, centres each letter on its slot }

  Board.SelectedObjects_Clear;
  PCBServer.PreProcess;

  For i := 0 To N - 1 Do
  Begin
    Ch := Copy(Text, i + 1, 1);

    If Outside Then
    Begin
      ThetaDeg := CentreDeg + ((N - 1) / 2 - i) * StepDeg;   { first letter on the left, walk clockwise }
      RotDeg   := ThetaDeg - 90;                              { reading direction = clockwise tangent }
    End
    Else
    Begin
      ThetaDeg := CentreDeg - ((N - 1) / 2 - i) * StepDeg;   { first letter on the left, walk anticlockwise }
      RotDeg   := ThetaDeg + 90;                              { reading direction = anticlockwise tangent }
    End;

    If Ch <> ' ' Then
    Begin
      { point on the baseline circle, then back off half a glyph along the reading direction
        because Altium anchors text at its bottom-left corner }
      Px := RadiusMM * Cos(ThetaDeg * DEG);
      Py := RadiusMM * Sin(ThetaDeg * DEG);
      Ax := Px - HalfW * Cos(RotDeg * DEG);
      Ay := Py - HalfW * Sin(RotDeg * DEG);

      { bottom overlay: the layout above is "as seen from the back"; mirror it into top-view coordinates }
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
      TextObj.Text      := Ch;
      TextObj.Size      := MMsToCoord(HeightMM);
      TextObj.Width     := MMsToCoord(StrokeMM);
      TextObj.MirrorFlag := Bottom;
      TextObj.Rotation  := NormDeg(RotDeg);
      TextObj.XLocation := Board.XOrigin + MMsToCoord(CX + Ax);
      TextObj.YLocation := Board.YOrigin + MMsToCoord(CY + Ay);

      Board.AddPCBObject(TextObj);
      PCBServer.SendMessageToRobots(TextObj.I_ObjectAddress, c_Broadcast, PCBM_EndModify, c_NoEventData);
      PCBServer.SendMessageToRobots(Board.I_ObjectAddress, c_Broadcast, PCBM_BoardRegisteration, TextObj.I_ObjectAddress);
      TextObj.Selected := True;
    End;
  End;

  PCBServer.PostProcess;
  Board.ViewManager_FullUpdate;
End;

{ ================================================================================
  THE STRINGS FOR THE ORNAMENT  -  edit these, then File > Run Script > pick one
  ================================================================================

  Every call below has the same 10 values, in this order:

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
  e.g. 16 chars x 1.9 mm at R 30 mm  ->  ~58 degrees.
  Over ~170 degrees the ends start running round the side - shrink Height/Pitch or split the line.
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
  PlaceArcText('TWNLK THE RED LIT ORNAMENT HAD A VERY SHINY LED AND IF YOU EVER SAW IT YOU WOULDN''T NEED A BATTERY ALL OF THE OTHER FARADS USED TO LAUGH AND CALL HIM NAMES THEY WOULDN''T LET POOR TWNLK JOIN IN ANY SOLAR GAMES THEN ONE FOGGY CHRISMAS EVE VIKRAM CAME TO SAY TWNKL WITH YOUR FET SO BRIGHT WON''T YOU LIGHT MY ROOM TONIGHT THEN HOW THE FARADS LOVED HIM AS THEY FLASHED THEIR LEDS TWNKL THE RED LIT ORNAMENT YOU''LL GO DOWN IN HYSTERESIS',
               35.0, 90, 1.6, 0.18, 1.45,
               True, eBottomOverlay, False, 'Arial');
End;


{ Parody Lines :

 'TWNLK the red lit ornament
  had a very shiny LED
  adn if you ever saw it
  you wouldn't need a battery

  All of the other farads
  used to laugh and call him names
  They wouldn't let poor TWNLK
  Join in any solar games

  Then one foggy Chrismas eve
  Vikram came to say

  TWNKL with your FET so bright
  won't you light my room tonight

  Then how the farads loved him
  as they flashed their LEDs
  TWNKL the red lit ornament
  you'll go down in hysteresis'

}
