function ImageLab()
% ImageLab - Apprendre . Restaurer . Extraire . Segmenter . Analyser
% MATLAB R2013a. Utilise les commandes (imfilter, fspecial, imnoise, ordfilt2,
% histeq, imadjust, edge...) SI l Image Processing Toolbox est disponible ;
% sinon des equivalents maison (conv2, interp2, histc...) prennent le relais.
% Pour forcer le mode "sans toolbox" :   global ILNOTB; ILNOTB = 1;   puis   ImageLab
% Lancement : taper  ImageLab  dans la Command Window de MATLAB.
% Chaines volontairement sans accents (evite les soucis d encodage).

C = theme();
modeTxt = 'sans toolbox';
if hasTB(), modeTxt = 'toolbox'; end
fig = figure('Name',['ImageLab - mode ' modeTxt],'NumberTitle','off', ...
    'MenuBar','none','ToolBar','none','Color',C.bg,'Units','pixels','Position',[15 30 1330 740]);
H.fig = fig; H.C = C; H.tab = 1;
H.S = newState();
mn = modNames(); nmod = numel(mn);

% ---------- titre et parcours en 4 etapes ----------
uicontrol('Parent',fig,'Style','text','Units','normalized','Position',[0.008 0.915 0.16 0.075], ...
    'String','IMAGE LAB','FontSize',24,'FontWeight','bold','BackgroundColor',C.bg, ...
    'ForegroundColor',C.title,'HorizontalAlignment','left');
H.txtSteps = uicontrol('Parent',fig,'Style','text','Units','normalized','Position',[0.010 0.886 0.36 0.030], ...
    'String','','FontSize',9,'BackgroundColor',C.bg,'ForegroundColor',C.muted,'HorizontalAlignment','left');

% ---------- assistant et mode ----------
H.bGuide = uicontrol('Parent',fig,'Style','pushbutton','Units','normalized','Position',[0.185 0.935 0.088 0.050], ...
    'String','Assistant','FontWeight','bold','FontSize',10,'BackgroundColor',C.mod(3,:),'ForegroundColor',C.dark, ...
    'Callback',@cbGuide,'TooltipString','Choisissez votre usage (photo, medical, objets) ; l assistant analyse ensuite l image et propose des solutions');
H.bMode = uicontrol('Parent',fig,'Style','pushbutton','Units','normalized','Position',[0.280 0.935 0.088 0.050], ...
    'String','Mode : Simple','FontWeight','bold','FontSize',9,'BackgroundColor',C.panel2,'ForegroundColor',C.dark, ...
    'Callback',@cbMode,'TooltipString','Simple : operations en langage clair. Expert : toutes les operations.');

H.txtProf = uicontrol('Parent',fig,'Style','text','Units','normalized','Position',[0.008 0.845 0.075 0.036], ...
    'String','Usage : a choisir','FontWeight','bold','FontSize',8,'BackgroundColor',C.bg,'ForegroundColor',C.title, ...
    'HorizontalAlignment','left','TooltipString','Usage choisi (a changer dans l Assistant)');

% ---------- barre laterale (modules) ----------
for k = 1:nmod
    H.side(k) = uicontrol('Parent',fig,'Style','pushbutton','Units','normalized', ...
        'Position',[0.008 0.800-(k-1)*0.071 0.075 0.063],'String',mn{k},'FontWeight','bold', ...
        'FontSize',9,'Callback',{@cbTab,k},'TooltipString',modTip(k));
end
H.axO = axes('Parent',fig,'Units','normalized','Position',[0.012 0.125 0.066 0.075]);
H.axW = axes('Parent',fig,'Units','normalized','Position',[0.012 0.020 0.066 0.075]);

% ---------- barre d outils ----------
x = 0.375; g = 0.005;
[H.bLoad,x]   = tbBtn(fig,x,0.062,'Charger',@cbLoad,'Ouvrir une image (Ctrl+O)',C.mod(1,:),C,g);
[H.bSample,x] = tbBtn(fig,x,0.062,'Exemple',@cbSample,'Charger une image d exemple pour essayer tout de suite',C.panel2,C,g);
[H.bSave,x]   = tbBtn(fig,x,0.078,'Enregistrer',@cbSave,'Enregistrer l image APRES (Ctrl+S)',C.panel2,C,g);
[H.bZoom,x]   = tbBtn(fig,x,0.066,'Agrandir',@cbZoom,'Ouvrir AVANT et APRES dans une grande fenetre',C.panel2,C,g);
[H.bVal,x]    = tbBtn(fig,x,0.122,'Valider -> Travail',@cbValidate,'Garder le resultat APRES comme image de travail',C.panel2,C,g);
[H.bUndo,x]   = tbBtn(fig,x,0.066,'Annuler',@cbUndo,'Annuler la derniere validation (Ctrl+Z)',C.panel2,C,g);
[H.bReset,x]  = tbBtn(fig,x,0.082,'Reinitialiser',@cbReset,'Revenir a l image originale',C.panel2,C,g);
[H.bHelp,x]   = tbBtn(fig,x,0.042,'Aide',@cbHelp,'Mode d emploi rapide',C.panel2,C,g); %#ok<NASGU>
nb = [H.bSave H.bZoom H.bVal H.bUndo H.bReset];

% ---------- panneau de controle ----------
pCtl = uipanel('Parent',fig,'Units','normalized','Position',[0.09 0.07 0.27 0.815], ...
    'BackgroundColor',C.panel,'BorderType','line','HighlightColor',C.mod(1,:),'ShadowColor',C.panel2);
H.pCtl = pCtl;
mkTxt(pCtl,[0.03 0.940 0.32 0.045],'Appliquer sur :',C);
H.popSrc = mkPop(pCtl,[0.36 0.945 0.61 0.045],{'Image de travail','Image originale','Dernier resultat'},@cbSrc);
set(H.popSrc,'TooltipString','Choisissez l image sur laquelle l operation sera appliquee');
H.chkAuto = uicontrol('Parent',pCtl,'Style','checkbox','Units','normalized','Position',[0.03 0.903 0.94 0.034], ...
    'String','Apercu en direct (mise a jour a chaque reglage)','Value',1,'BackgroundColor',C.panel, ...
    'ForegroundColor',C.txt,'FontSize',9,'TooltipString','Decochez pour ne calculer qu au clic sur le bouton d action');
H.info = uicontrol('Parent',pCtl,'Style','edit','Max',2,'Min',0,'Units','normalized', ...
    'Position',[0.03 0.02 0.94 0.39],'HorizontalAlignment','left','Enable','inactive', ...
    'BackgroundColor',C.cream,'ForegroundColor',C.dark,'FontSize',9);

btnTxt = {'Appliquer la transformation','Ajouter le bruit','Appliquer le filtre','Extraire', ...
          'Appliquer dans Fourier','Appliquer','Analyser','Segmenter','Appliquer l operation'};
H.pop = cell(1,nmod); H.sld = cell(1,nmod); H.lbl = cell(1,nmod);
H.sld2 = cell(1,nmod); H.lbl2 = cell(1,nmod); H.page = cell(1,nmod);
for k = 1:nmod
    col = C.mod(k,:); M = modDef(k);
    pg = uipanel('Parent',pCtl,'Units','normalized','Position',[0 0.43 1 0.47],'BorderType','none', ...
        'BackgroundColor',C.panel,'Visible','off');
    H.page{k} = pg;
    uicontrol('Parent',pg,'Style','text','Units','normalized','Position',[0 0.92 1 0.08], ...
        'String',['  ' upper(mn{k}) '  -  ' modTip(k)],'BackgroundColor',col,'ForegroundColor',C.dark, ...
        'FontWeight','bold','HorizontalAlignment','left','FontSize',9);
    H.pop{k} = mkPop(pg,[0.05 0.78 0.90 0.11],M.ops(:,1),{@cbOp,k});
    if k ~= 6
        y1 = 0.68; ys1 = 0.62;
        if k == 3, y1 = 0.58; ys1 = 0.52; end
        if k == 9, y1 = 0.54; ys1 = 0.48; end
        H.lbl{k} = mkTxt(pg,[0.05 y1 0.90 0.08],'',C);
        H.sld{k} = uicontrol('Parent',pg,'Style','slider','Units','normalized', ...
            'Position',[0.05 ys1 0.90 0.06],'Min',0,'Max',1,'Value',0.5,'Callback',{@cbSld,k}, ...
            'TooltipString','Faites glisser pour regler');
        if any(k == [1 4 8])
            H.lbl2{k} = mkTxt(pg,[0.05 0.52 0.90 0.08],'',C);
            H.sld2{k} = uicontrol('Parent',pg,'Style','slider','Units','normalized', ...
                'Position',[0.05 0.46 0.90 0.06],'Min',0,'Max',1,'Value',0.5,'Callback',{@cbSld2,k}, ...
                'TooltipString','Faites glisser pour regler');
        end
    end
    if k ~= 3 && k ~= 6
        nb(end+1) = mkBtn(pg,[0.05 0.26 0.90 0.16],btnTxt{k},{@cbApply,k},'Calcule le resultat (affiche dans APRES)',col,C); %#ok<AGROW>
    end
end
% page 3 : filtres
pg = H.page{3}; col = C.mod(3,:);
mkTxt(pg,[0.05 0.68 0.45 0.08],'Taille du masque :',C);
H.popSz3 = mkPop(pg,[0.50 0.67 0.45 0.10],{'3 x 3','5 x 5','7 x 7','9 x 9'},{@cbExtra,3});
nb(end+1) = mkBtn(pg,[0.05 0.36 0.90 0.13],'Appliquer le filtre',{@cbApply,3},'Applique le filtre choisi',col,C);
nb(end+1) = mkBtn(pg,[0.05 0.21 0.90 0.13],'Quel est le meilleur filtre ?',@cbBest,'Teste 10 filtres x 3 tailles et classe par PSNR',col,C);
nb(end+1) = mkBtn(pg,[0.05 0.06 0.90 0.13],'Matrice bruit x filtre',@cbMatrix,'Teste chaque bruit avec chaque filtre',col,C);
% page 6 : morphologie
pg = H.page{6}; col = C.mod(6,:);
mkTxt(pg,[0.05 0.66 0.40 0.09],'Element structurant :',C);
H.popSE  = mkPop(pg,[0.05 0.54 0.42 0.11],{'Carre','Croix','Disque'},{@cbExtra,6});
H.popSz6 = mkPop(pg,[0.53 0.54 0.42 0.11],{'3 x 3','5 x 5','7 x 7','9 x 9','11 x 11'},{@cbExtra,6});
nb(end+1) = mkBtn(pg,[0.05 0.28 0.90 0.16],'Appliquer',{@cbApply,6},'Applique l operation morphologique',col,C);
% page 7 : avertissement
uicontrol('Parent',H.page{7},'Style','text','Units','normalized','Position',[0.05 0.03 0.90 0.18], ...
    'String','Outil pedagogique, pas un diagnostic medical.','BackgroundColor',C.panel, ...
    'ForegroundColor',C.warn,'FontAngle','italic');
% page 8 : segmentation (conseil)
uicontrol('Parent',H.page{8},'Style','text','Units','normalized','Position',[0.05 0.03 0.90 0.18], ...
    'String','Croissance : cliquez un germe sur AVANT.','BackgroundColor',C.panel, ...
    'ForegroundColor',C.muted,'FontAngle','italic');
% page 9 : deuxieme image
pg = H.page{9}; col = C.mod(9,:);
mkBtn(pg,[0.05 0.66 0.55 0.10],'Charger la 2eme image',@cbLoad2,'Charge img2 (redimensionnee a la taille de la source)',col,C);
H.lblImg2 = mkTxt(pg,[0.62 0.66 0.35 0.09],'(aucune)',C);
H.needBtn = nb;

% ---------- zone d images ----------
H.axA = axes('Parent',fig,'Units','normalized','Position',[0.375 0.43 0.285 0.45]);
H.axB = axes('Parent',fig,'Units','normalized','Position',[0.690 0.43 0.285 0.45]);
H.stA = mkTxt(fig,[0.375 0.395 0.285 0.03],'',C); set(H.stA,'BackgroundColor',C.bg,'FontSize',8,'ForegroundColor',C.muted);
H.stB = mkTxt(fig,[0.690 0.395 0.285 0.03],'',C); set(H.stB,'BackgroundColor',C.bg,'FontSize',8,'ForegroundColor',C.muted);
H.hA = axes('Parent',fig,'Units','normalized','Position',[0.385 0.11 0.27 0.22]);
H.hB = axes('Parent',fig,'Units','normalized','Position',[0.700 0.11 0.27 0.22]);
H.txtMet = uicontrol('Parent',fig,'Style','text','Units','normalized','Position',[0.09 0.035 0.90 0.03], ...
    'BackgroundColor',C.bg,'ForegroundColor',C.ok,'HorizontalAlignment','left','FontSize',9);
H.txtStat = uicontrol('Parent',fig,'Style','text','Units','normalized','Position',[0.09 0.003 0.90 0.03], ...
    'BackgroundColor',C.bg,'ForegroundColor',C.txt,'HorizontalAlignment','left','FontSize',10, ...
    'String','  Etape 1 sur 4 : cliquez sur "Charger" (ou "Exemple" pour essayer tout de suite).');
set(fig,'WindowKeyPressFcn',@cbKey);

H.profile = 0; H = applyMode(H,true); H = layoutSide(H);
for k = 1:nmod, setupParam(H,k); end
H = switchTab(H,1);
guidata(fig,H);
refresh(H);
openGuide(H);
end

% =====================================================================
%  THEME ET CONSTRUCTION
% =====================================================================
function C = theme()
% palette douce et calme : fonds clairs chauds, accents pastel
C.bg = [0.95 0.94 0.91]; C.panel = [0.99 0.98 0.96]; C.panel2 = [0.88 0.86 0.82];
C.txt = [0.20 0.22 0.25]; C.muted = [0.46 0.48 0.48]; C.dark = [0.17 0.19 0.22]; C.cream = [0.98 0.96 0.90];
C.ok = [0.25 0.48 0.38]; C.title = [0.30 0.48 0.47]; C.warn = [0.72 0.40 0.28];
C.mod = [0.93 0.78 0.55; 0.89 0.63 0.62; 0.58 0.78 0.68; 0.74 0.81 0.56; ...
         0.73 0.68 0.87; 0.86 0.69 0.79; 0.92 0.70 0.52; 0.52 0.75 0.77; 0.79 0.75 0.81];
C.tint = 0.4*C.mod + 0.6;
end
function s = modTip(k)
t = {'geometrie, tons, couleurs','ajouter un defaut a l image','restaurer, lisser, affiner', ...
     'contours, coins, objets','analyse en frequences','formes et regions binaires', ...
     'zones suspectes (pedagogique)','separer objets et fond','operations sur deux images'};
s = t{k};
end
function A = sampleImage()
% image d exemple : fond degrade, formes de niveaux de gris differents, texture rayee
n = 256; [X,Y] = meshgrid(linspace(0,1,n));
bg = 0.55 + 0.15*(X - 0.5) + 0.10*(Y - 0.5);
R = bg + 0.05; G = bg; B = bg - 0.08;
disc = (X - 0.28).^2 + (Y - 0.32).^2 < 0.035;
rect = X > 0.55 & X < 0.88 & Y > 0.15 & Y < 0.42;
tri = Y > 0.60 & Y < 0.90 & abs(X - 0.25) < (Y - 0.60)*0.6;
dd = sqrt((X - 0.72).^2 + (Y - 0.72).^2); ring = dd > 0.10 & dd < 0.14;
stripes = X > 0.52 & X < 0.92 & Y > 0.60 & Y < 0.88 & ~ring;
R(disc) = 0.92; G(disc) = 0.85; B(disc) = 0.55;
R(rect) = 0.22; G(rect) = 0.28; B(rect) = 0.35;
R(tri) = 0.40; G(tri) = 0.62; B(tri) = 0.45;
R(ring) = 0.95; G(ring) = 0.60; B(ring) = 0.55;
t = 0.5 + 0.25*sin(70*X);
R(stripes & ~ring) = t(stripes & ~ring); G(stripes & ~ring) = t(stripes & ~ring); B(stripes & ~ring) = t(stripes & ~ring);
A = min(max(cat(3,R,G,B),0),1);
end
function n = modNames()
n = {'Transformer','Bruit','Filtres','Extraire','Spectre','Morpho','Analyse','Segmentation','Images 2'};
end
function S = newState()
S = struct('orig',[],'work',[],'res',[],'src',[],'hist',{{}},'opName','','srcName','','img2',[]);
end
function m = mk(img,ref)
m = struct('img',img,'ref',ref);
end
function h = mkBtn(p,pos,str,cb,tip,col,C)
h = uicontrol('Parent',p,'Style','pushbutton','Units','normalized','Position',pos,'String',str, ...
    'Callback',cb,'TooltipString',tip,'FontWeight','bold','BackgroundColor',col, ...
    'ForegroundColor',C.dark,'FontSize',9);
end
function [h,xn] = tbBtn(p,x,w,str,cb,tip,col,C,gap)
fg = C.dark; if sum(col) < 1.5, fg = C.txt; end
h = uicontrol('Parent',p,'Style','pushbutton','Units','normalized','Position',[x 0.918 w 0.055], ...
    'String',str,'Callback',cb,'TooltipString',tip,'FontWeight','bold','BackgroundColor',col, ...
    'ForegroundColor',fg,'FontSize',9);
xn = x + w + gap;
end
function h = mkTxt(p,pos,str,C)
h = uicontrol('Parent',p,'Style','text','Units','normalized','Position',pos,'String',str, ...
    'BackgroundColor',C.panel,'ForegroundColor',C.txt,'HorizontalAlignment','left','FontSize',9);
end
function h = mkPop(p,pos,list,cb)
h = uicontrol('Parent',p,'Style','popupmenu','Units','normalized','Position',pos,'String',list, ...
    'Callback',cb,'BackgroundColor','w','FontSize',9);
end

function t = hasTB()
% vrai si les commandes (Image Processing Toolbox) sont utilisables
global ILNOTB
persistent c
if ~isempty(ILNOTB) && ILNOTB, t = false; return; end
if isempty(c)
    c = exist('imfilter','file') > 0 && exist('fspecial','file') > 0 && exist('ordfilt2','file') > 0;
    if c
        try c = license('test','image_toolbox') == 1; catch, end %#ok<CTCH>
    end
end
t = c;
end
% =====================================================================
%  DEFINITION DES MODULES : {nom, pmin, pmax, pdef, format, explication}
% =====================================================================
function M = modDef(k)
switch k
case 1
M.ops = {
'Rotation 90 deg a droite',NaN,0,0,'','Rotation de 90 degres dans le sens horaire : le pixel (i,j) va en (j, M-i+1). Simple permutation de pixels, aucune perte. Usage : redresser une image.';
'Rotation 90 deg a gauche',NaN,0,0,'','Rotation de 90 degres dans le sens anti-horaire. Aucune perte.';
'Rotation libre (angle)',-180,180,30,'Angle : %.0f degres','Rotation d un angle quelconque autour du centre. Pour chaque pixel de sortie, on calcule la position source par la rotation inverse puis on interpole (bilineaire). Les coins non couverts deviennent noirs.';
'Miroir horizontal',NaN,0,0,'','Symetrie gauche-droite : la colonne j devient N-j+1. Usage : effet reflet, augmentation de donnees.';
'Miroir vertical',NaN,0,0,'','Symetrie haut-bas : la ligne i devient M-i+1.';
'Redimensionner (echelle)',0.25,2,0.5,'Echelle : x%.2f','Change la taille par interpolation bilineaire. Reduire perd des details, agrandir en invente (flou). Usage : accelerer les calculs, adapter la taille.';
'Negatif',NaN,0,0,'','s = 1 - e. Inverse les niveaux : les details clairs sur fond sombre (radiographies) deviennent plus faciles a voir.';
'Niveaux de gris',NaN,0,0,'','Luminance Y = 0.2989 R + 0.5870 V + 0.1140 B (ponderation de la sensibilite de l oeil). Reduit l image a un canal : base de la plupart des analyses.';
'Luminosite',-0.5,0.5,0.2,'Decalage : %+.2f','s = e + b. Ajoute une constante : eclaircit (b>0) ou assombrit (b<0). Les valeurs sont ensuite coupees dans [0,1].';
'Contraste',0.5,3,1.5,'Facteur : %.2f','s = a (e - 0.5) + 0.5. a>1 ecarte les niveaux clairs et sombres (plus de contraste), a<1 les rapproche.';
'Correction gamma',0.2,3,0.6,'Gamma : %.2f (<1 eclaircit, >1 assombrit)','s = e^gamma. Transformation non lineaire : gamma<1 revele les details des zones sombres, gamma>1 ceux des zones claires.';
'Egalisation d histogramme',NaN,0,0,'','Utilise la fonction de repartition cumulee (CDF) de l histogramme comme table de correspondance. Etale les niveaux de gris : le contraste global augmente. Comparez les deux histogrammes.';
'Etirement lineaire (normalisation)',NaN,0,0,'','Etire l intervalle [min,max] de l image sur [0,1] : s = (e-min)/(max-min). Plus doux que l egalisation, il conserve la forme de l histogramme.';
'Binarisation (Otsu)',NaN,0,0,'','Seuil choisi automatiquement en maximisant la variance inter-classes de l histogramme. Resultat noir et blanc : base de la segmentation fond/objet.';
'Seuillage manuel',0,1,0.5,'Seuil : %.2f','s = 1 si e > seuil, sinon 0. A vous de choisir le seuil : comparez avec Otsu.';
'Quantification (niveaux)',2,32,8,'Nombre de niveaux : %.0f','Reduit le nombre de niveaux : effet de posterisation, simule une compression. Le PSNR (en bas) mesure la degradation.';
'Recadrage central',20,100,60,'Taille conservee : %.0f %%','Garde la partie centrale de l image (zoom). Utile pour isoler une zone d interet.';
'Cisaillement horizontal',-0.5,0.5,0.2,'Cisaillement : %+.2f','Deforme l image en decalant chaque ligne proportionnellement a sa hauteur (transformation affine).';
'Transposee',NaN,0,0,'','Echange lignes et colonnes : B(i,j) = A(j,i). Equivaut a une symetrie par rapport a la diagonale.';
'Multiplication par un facteur',0.1,3,0.2,'Facteur : x%.2f','s = a . e. a<1 assombrit, a>1 eclaircit (valeurs coupees a 1).';
'Racine carree',NaN,0,0,'','s = racine(e) : eclaircit les zones sombres (cas particulier de la correction gamma avec gamma = 0.5).';
'Espace HSV (affichage)',NaN,0,0,'','Convertit RGB vers HSV (teinte, saturation, valeur) et affiche les trois canaux comme une image RGB. Les couleurs etranges sont normales : ce sont H, S et V.';
'Espace NTSC / YIQ (affichage)',NaN,0,0,'','Convertit RGB vers YIQ : Y = 0.299 R + 0.587 V + 0.114 B (luminance), I et Q = chrominance. Les valeurs negatives de I et Q sont coupees a l affichage.';
'Recadrage automatique (imadjust)',NaN,0,0,'','Etire la dynamique entre les percentiles 1 % et 99 % (stretchlim) puis ramene sur [0,1] : equivalent de imadjust(A).';
'Recadrage : plage d entree',0,0.9,0.2,'Entree basse : %.2f','imadjust(A,[bas haut],[0 1]) : les niveaux inferieurs a bas deviennent 0, ceux superieurs a haut deviennent 1, le reste est etire.';
'Recadrage : plage de sortie',0,0.95,0.8,'Sortie basse : %.2f','imadjust(A,[0 1],[bas haut]) : comprime la dynamique dans [bas,haut]. Exemple avec [0.8 1] : image plus claire et moins contrastee.';
'Valeurs extremes -> 120 (retine)',0,60,5,'Seuil bas : %.0f / 255','Les pixels <= seuil bas ou >= seuil haut sont remplaces par 120 (image de la retine) : elimine les pixels satures ou le fond noir qui faussent l histogramme.'};
case 2
M.ops = {
'Gaussien',0.01,0.5,0.1,'Ecart-type sigma = %.2f','Bruit additif de loi normale, moyenne nulle : s = e + b. Cause : agitation thermique du capteur. Filtres efficaces : Gaussien, Moyenne, Wiener, Moyenne geometrique, Bilateral.';
'Poivre et sel',1,50,5,'Densite : %.0f %% des pixels','Pixels remplaces au hasard par du noir (poivre) ou du blanc (sel). Cause : erreurs de transmission, pixels defectueux. Meilleur filtre : MEDIAN.';
'Sel seul',1,50,5,'Densite de sel : %.0f %%','Uniquement des pixels blancs. Filtres adaptes : Minimum, Contre-harmonique Q negatif.';
'Poivre seul',1,50,5,'Densite de poivre : %.0f %%','Uniquement des pixels noirs. Filtres adaptes : Maximum, Contre-harmonique Q positif.';
'Speckle (multiplicatif)',0.01,0.5,0.04,'Variance = %.2f','Bruit multiplicatif s = e + e.b : plus le pixel est clair, plus le bruit est fort. Cause : echographie, radar. Filtres : Wiener, Median, Moyenne geometrique.';
'Poisson (approx.)',0.01,0.5,0.1,'Intensite = %.2f','Bruit de photons : l ecart-type depend de l intensite du pixel. Cause : faible luminosite, imagerie medicale. Approxime ici par une gaussienne de variance proportionnelle a l intensite. Filtres : Wiener, Gaussien.';
'Uniforme',0.01,0.5,0.1,'Amplitude (ecart-type) = %.2f','Bruit additif reparti uniformement (erreurs de quantification). Filtres : Moyenne, Point milieu, Moyenne tronquee.';
'Periodique (sinusoidal)',0.01,0.5,0.15,'Amplitude = %.2f','Somme de sinusoides (motif de rayures). Cause : interferences electriques. Il apparait comme des pics dans le spectre : utilisez Spectre > Notch automatique.'};
case 3
M.ops = {
'Moyenne',NaN,0,0,'','LINEAIRE passe-bas. Remplace chaque pixel par la moyenne de son voisinage. IDEAL contre : bruit gaussien/uniforme faible. LIMITES : floute les contours, inefficace sur poivre et sel.';
'Gaussien',0.1,3,0.9,'Ecart-type sigma = %.2f','LINEAIRE passe-bas. Moyenne ponderee : les pixels proches du centre comptent plus ; sigma est reglable (0.1 = presque pas de lissage, 0.9 = lissage net). Lissage plus naturel que la moyenne. IDEAL contre : bruit gaussien. LIMITES : floute les details fins.';
'Median',NaN,0,0,'','NON LINEAIRE (tri). Remplace le pixel par la valeur mediane du voisinage : elimine les valeurs aberrantes en gardant les contours. IDEAL contre : poivre et sel. LIMITES : efface les lignes tres fines, plus lent.';
'Wiener adaptatif',NaN,0,0,'','ADAPTATIF. Utilise la moyenne et la variance locales : lisse les zones homogenes, preserve les zones tres contrastees. IDEAL contre : gaussien, speckle, Poisson. LIMITES : mal adapte au poivre et sel.';
'Minimum',NaN,0,0,'','NON LINEAIRE (erosion en niveaux de gris). Garde la valeur minimale du voisinage : elargit les zones sombres. IDEAL contre : bruit sel. LIMITES : assombrit, amplifie le poivre.';
'Maximum',NaN,0,0,'','NON LINEAIRE (dilatation en niveaux de gris). Garde la valeur maximale du voisinage : elargit les zones claires. IDEAL contre : bruit poivre. LIMITES : eclaircit, amplifie le sel.';
'Point milieu',NaN,0,0,'','NON LINEAIRE. Moyenne entre le minimum et le maximum du voisinage. IDEAL contre : bruit gaussien et uniforme. LIMITES : sensible aux valeurs extremes.';
'Moyenne tronquee (alpha)',NaN,0,0,'','NON LINEAIRE. Trie le voisinage, retire 20 % des valeurs les plus faibles et 20 % des plus fortes, puis fait la moyenne. IDEAL contre : bruit MIXTE (gaussien + poivre et sel). Compromis moyenne/median.';
'Moyenne geometrique',NaN,0,0,'','NON LINEAIRE. Produit des pixels a la puissance 1/n^2 (calcule via exp de la moyenne des log). Lisse comme la moyenne mais perd moins de details. IDEAL contre : bruit gaussien.';
'Contre-harmonique Q=+1.5',NaN,0,0,'','NON LINEAIRE. Rapport somme(f^(Q+1)) / somme(f^Q). Avec Q>0 : elimine le bruit POIVRE (pixels noirs). ATTENTION : aggrave le bruit sel.';
'Contre-harmonique Q=-1.5',NaN,0,0,'','NON LINEAIRE. Meme formule avec Q<0 : elimine le bruit SEL (pixels blancs). ATTENTION : aggrave le bruit poivre.';
'Bilateral (preserve les contours)',NaN,0,0,'','NON LINEAIRE. Chaque voisin est pondere par sa distance ET par sa ressemblance en intensite (sigma_s = n/3, sigma_r = 0.1). Lisse sans flouter les contours. IDEAL contre : gaussien. LIMITES : lent.';
'Rehaussement (Laplacien)',NaN,0,0,'','LINEAIRE passe-haut (3x3 fixe). Image - Laplacien : accentue les details et la nettete. USAGE : images floues. ATTENTION : amplifie fortement le bruit.';
'Masque flou (unsharp)',NaN,0,0,'','LINEAIRE. s = e + 1.5 (e - e_lissee) : ajoute les details (image - version floue). Technique classique de nettete en photo. ATTENTION : amplifie le bruit.';
'Filtre d ordre k (ordfilt2)',1,49,5,'Rang k = %.0f (1 = min, n^2 = max, milieu = mediane)','NON LINEAIRE. Trie les n^2 valeurs du voisinage et garde la k-ieme (ordfilt2). k = 1 : minimum, k = n^2 : maximum, k = (n^2+1)/2 : mediane (3x3 : k = 5). Generalise les filtres Minimum / Median / Maximum.'};
case 4
M.ops = {
'Contours : Sobel',0,1,0.2,'Seuil : %.2f (0 = carte du gradient)','Gradient par deux masques 3x3 (horizontal et vertical), module = racine(Gx^2 + Gy^2). Robuste au bruit grace au lissage integre.';
'Contours : Prewitt',0,1,0.2,'Seuil : %.2f (0 = carte du gradient)','Comme Sobel mais sans ponderation centrale (poids 1,1,1). Un peu plus sensible au bruit.';
'Contours : Roberts',0,1,0.2,'Seuil : %.2f (0 = carte du gradient)','Masques 2x2 : -1 0 / 0 1 et 0 -1 / 1 0 (differences croisees sur la diagonale). Tres rapide, contours fins mais tres sensible au bruit.';
'Contours : Laplacien',0,1,0.2,'Seuil : %.2f (0 = valeur absolue brute)','Derivee seconde (masque 0 1 0 / 1 -4 1 / 0 1 0). Detecte les contours dans toutes les directions mais amplifie le bruit.';
'Contours : LoG (zero-crossing)',0,1,0.1,'Seuil de pente : %.2f','Laplacien de Gaussienne (Marr-Hildreth) : lissage gaussien puis Laplacien, contours = passages par zero. Contours fermes et fins.';
'Contours : Canny simplifie',0.05,0.6,0.2,'Seuil haut : %.2f x gradient max','Lissage gaussien, gradient de Sobel, suppression des non-maxima (contours d 1 pixel), seuillage par hysteresis. Reference des detecteurs de contours.';
'Coins de Harris',0.01,0.5,0.1,'Seuil relatif : %.2f','Detecte les coins (points d interet) avec la matrice des gradients locaux : R = det(M) - 0.04 trace(M)^2. Utilise en recalage et reconnaissance.';
'Objets (composantes connexes)',10,500,40,'Surface minimale : %.0f px','Binarisation d Otsu puis etiquetage des composantes connexes (8-connexite). Chaque objet recoit une couleur. Le nombre d objets et leur surface sont affiches.';
'Segmentation K-moyennes',2,6,3,'Nombre de classes : %.0f','Regroupe les pixels en k classes de niveaux de gris (algorithme des k-moyennes sur l histogramme). Chaque classe est coloree.';
'Canal Rouge',NaN,0,0,'','Extrait le plan R de l image couleur.';
'Canal Vert',NaN,0,0,'','Extrait le plan V de l image couleur.';
'Canal Bleu',NaN,0,0,'','Extrait le plan B de l image couleur.';
'Teinte (HSV)',NaN,0,0,'','Canal H de l espace HSV : la couleur pure, independante de l eclairage. Utile pour segmenter par couleur.';
'Saturation (HSV)',NaN,0,0,'','Canal S : intensite de la couleur (0 = gris, 1 = couleur vive).';
'Valeur (HSV)',NaN,0,0,'','Canal V : luminosite (maximum de R,V,B).';
'Plan de bits',1,8,8,'Plan de bits : %.0f (8 = poids fort)','Extrait un bit de chaque pixel (0 ou 1). Les plans de poids fort contiennent la structure, ceux de poids faible ressemblent a du bruit.';
'Texture : ecart-type local',NaN,0,0,'','Ecart-type des niveaux de gris dans une fenetre 7x7 : zones lisses = sombres, zones texturees = claires.';
'Texture : LBP',NaN,0,0,'','Motifs binaires locaux : chaque pixel est compare a ses 8 voisins, le code obtenu (0..255) decrit la micro-texture. Tres utilise en reconnaissance.';
'Sobel : gradient Gx',NaN,0,0,'','Gx = image * masque de Sobel (conv2) : Hx = fspecial(sobel), Gx = conv2(a,Hx). Reponse aux transitions dans une direction (valeur absolue affichee).';
'Sobel : gradient Gy',NaN,0,0,'','Gy = image * transposee du masque. Reponse aux transitions dans l autre direction (valeur absolue affichee).';
'Sobel : norme max(|Gx|,|Gy|) + seuil',0,500,70,'Seuil : %.0f (0 = norme seule, echelle 0-255)','Methode classique : norme = max(|Gx|,|Gy|) puis SEUILLAGE SIMPLE : un pixel est contour si norme > seuil (par exemple 70). Variez le seuil !';
'Kirsch (8 directions)',0,1,0.3,'Seuil : %.2f (0 = carte)','Les 8 masques de Kirsch (rotations de -5 -5 -5 / 3 0 3 / 3 3 3). On garde la reponse maximale : contours dans toutes les directions.';
'Laplacien : masques H1 H2 H3',1,3,1,'Masque H%.0f','Trois masques : H1 = 0 -1 0 / -1 4 -1 / 0 -1 0 (4 voisins), H2 = -1 -1 -1 / -1 8 -1 / -1 -1 -1 (8 voisins), H3 = 1 -2 1 / -2 4 -2 / 1 -2 1. Derivee seconde : tres sensible au bruit (valeur absolue affichee).';
'Contours : maxima locaux du gradient',0.05,0.8,0.2,'Seuil du gradient : %.2f x max','Methode des maxima locaux : un pixel est contour si son gradient est superieur a celui de ses 2 voisins dans la direction du gradient (contours fins, 1 pixel), puis seuillage simple.';
'Contours : seuillage par hysteresis',0.02,0.9,0.1,'Seuil bas T1 : %.2f x max','Methode classique : deux seuils T1 < T2. Sous T1 : pas de contour. Au-dessus de T2 : contour sur. Entre les deux : contour seulement s il est connexe a un contour sur. Le bruit isole disparait.';
'Contours fermes (hysteresis)',0.02,0.9,0.1,'Seuil bas T1 : %.2f x max','Apres l hysteresis, une fermeture morphologique (dilatation puis erosion 3x3) rejoint les contours interrompus : etape fermeture des contours, version simple.';
'Contours superposes a l image',0,1,0.2,'Seuil : %.2f','Contours de Sobel ajoutes a l image en blanc avec saturation : img + contour x 255, limite a 255.';
'edge : Sobel / Prewitt / Roberts',1,3,1,'Methode : %.0f  (1 Sobel, 2 Prewitt, 3 Roberts)','Equivalent de edge(a, methode, both) : le seuil est choisi automatiquement. Utilise la vraie commande edge si la toolbox est disponible.'};
case 5
M.ops = {
'Spectre de Fourier (amplitude)',NaN,0,0,'','Affiche log(1 + |TF|) avec le centre = basses frequences (formes generales) et les bords = hautes frequences (details, bruit). Des pics isoles = motif periodique.';
'Passe-bas ideal',0.02,1,0.25,'Frequence de coupure D0 = %.2f','Garde les frequences inferieures a D0. Floute, mais cree des ondulations (effet de Gibbs / ringing) a cause de la coupure brutale.';
'Passe-bas Butterworth (ordre 2)',0.02,1,0.25,'Frequence de coupure D0 = %.2f','Coupure progressive : H = 1/(1+(D/D0)^4). Peu d ondulations, bon compromis.';
'Passe-bas gaussien',0.02,1,0.25,'Frequence de coupure D0 = %.2f','H = exp(-D^2/(2 D0^2)). Aucune ondulation : equivalent frequentiel du filtre gaussien spatial.';
'Passe-haut ideal',0.02,1,0.10,'Frequence de coupure D0 = %.2f','Garde les frequences superieures a D0 : fait ressortir les contours (affichage decale de +0.5).';
'Passe-haut Butterworth',0.02,1,0.10,'Frequence de coupure D0 = %.2f','Version progressive du passe-haut (affichage decale de +0.5).';
'Passe-haut gaussien',0.02,1,0.10,'Frequence de coupure D0 = %.2f','H = 1 - exp(-D^2/(2 D0^2)) : contours sans ondulations (affichage decale de +0.5).';
'Passe-bande (anneau)',0.05,0.9,0.30,'Frequence centrale = %.2f','Garde un anneau de frequences autour de D0 : isole une echelle de details (affichage decale de +0.5).';
'Notch automatique (bruit periodique)',2,10,5,'Sensibilite k = %.1f (petit = plus de pics retires)','Detecte les pics du spectre (ecart > k ecarts-types a la moyenne locale), les met a zero puis reconstruit l image. Supprime les rayures du bruit periodique.';
'Homomorphique (corrige l eclairage)',0.02,0.5,0.10,'D0 = %.2f','Passe au log, filtre en frequence (reduit l eclairage lent, accentue la reflectance), puis revient par exp. Corrige les images mal eclairees.';
'Compression (garder p % de Fourier)',1,50,10,'Coefficients conserves : %.0f %%','Ne garde que les p % de coefficients de plus forte amplitude puis reconstruit. Le PSNR mesure la perte : principe de la compression frequentielle.';
'Spectre colore (imagesc)',NaN,0,0,'','Meme spectre log(abs(fftshift(fft2(a)))) affiche en couleurs comme avec imagesc (palette jet).'};
case 6
M.ops = {
'Erosion',NaN,0,0,'','Minimum sous l element structurant : retrecit les objets clairs, supprime les petits points clairs.';
'Dilatation',NaN,0,0,'','Maximum sous l element structurant : agrandit les objets clairs, comble les petits trous.';
'Ouverture',NaN,0,0,'','Erosion puis dilatation : supprime les petits objets clairs sans changer la taille des gros.';
'Fermeture',NaN,0,0,'','Dilatation puis erosion : bouche les petits trous sombres et relie des objets proches.';
'Gradient morphologique',NaN,0,0,'','Dilatation - erosion : met en evidence les contours des objets.';
'Top-hat (blanc)',NaN,0,0,'','Image - ouverture : extrait les petits details clairs (taches, lumieres).';
'Black-hat (noir)',NaN,0,0,'','Fermeture - image : extrait les petits details sombres (fissures, pores).';
'Contour interne',NaN,0,0,'','Image - erosion : contour fin a l interieur des objets (surtout pour images binaires).';
'Lissage (ouverture + fermeture)',NaN,0,0,'','Ouverture puis fermeture : nettoie une image binaire bruitee. Astuce : binarisez d abord avec Otsu (module Transformer).'};
case 7
M.ops = {
'Anomalies claires',1,4,2,'Seuil k = %.1f ecarts-types','Apres lissage gaussien 5x5, les pixels plus clairs que moyenne + k.sigma sont colores en rouge (puis ouverture morphologique pour retirer les points isoles). Exemples : calcifications, exsudats.';
'Anomalies sombres',1,4,2,'Seuil k = %.1f ecarts-types','Pixels plus sombres que moyenne - k.sigma (le fond noir est ignore). Exemples : lesions sombres, microanevrismes, kystes.';
'Anomalies de texture',1,4,2,'Seuil k = %.1f ecarts-types','Repere les zones dont l ecart-type local est anormalement eleve (zones tres heterogenes).';
'Segmentation + surface (Otsu)',NaN,0,0,'','Isole l objet avec le seuil d Otsu, le surligne et calcule le pourcentage de surface qu il occupe.';
'Carte de chaleur (ecart local)',NaN,0,0,'','|pixel - moyenne locale 31x31| / sigma, affiche en palette chaude : le rouge/jaune montre les zones qui s ecartent de leur voisinage.';
'Contraste local (clarte)',1,4,2,'Gain local = %.1f','s = mu_local + g (e - mu_local) : amplifie les ecarts locaux sans changer l eclairage general. Utile pour reveler des structures peu visibles.'};
case 8
M.ops = {
'Seuillage simple (pixel > seuil)',0,1,0.5,'Seuil : %.2f','Seuillage manuel simple : les pixels dont le niveau de gris est superieur au seuil sont codes a 1 (blanc), les autres a 0 : image binaire objets / fond.';
'Seuillage simple inverse (< seuil)',0,1,0.5,'Seuil : %.2f','Variante : on code a 1 les pixels INFERIEURS au seuil (objets sombres sur fond clair).';
'Seuillage par bornes (2 seuils)',0,1,0.3,'Seuil 1 (borne basse) : %.2f','Deux seuils : seul le pixel dont le niveau est compris entre seuil1 et seuil2 est code a 1. Detecte les objets dont les niveaux de gris sont dans un intervalle donne.';
'Seuillage a 1 seuil (2 niveaux)',0,1,0.35,'Seuil : %.2f  (90/255 = 0.35)','Si pixel < seuil alors 50, sinon 150. Regardez l histogramme APRES : deux pics seulement.';
'Seuillage a 2 seuils (3 niveaux)',0,1,0.24,'Seuil 1 : %.2f  (60/255 = 0.24)','Regle : pixel >= seuil 2 -> 50 ; pixel < seuil 1 -> 150 ; sinon 200. Trois classes de gris.';
'Seuil auto : Otsu',NaN,0,0,'','Detection automatique basee sur l histogramme : seuil qui maximise la variance inter-classes. Le seuil trouve est affiche.';
'Seuil auto : vallee histogramme',NaN,0,0,'','Histogramme bimodal : on repere les deux pics principaux et on prend le minimum de l histogramme situe entre eux. Le seuil trouve est affiche.';
'Seuil auto : iteratif (isodata)',NaN,0,0,'','On part de la moyenne, puis T = (moyenne des pixels <= T + moyenne des pixels > T) / 2, jusqu a convergence.';
'Croissance de regions (clic)',0.02,0.5,0.1,'Tolerance : %.2f autour du germe','On clique un germe sur l image AVANT. La region grandit de voisin en voisin tant que le niveau de gris reste proche de celui du germe (critere d homogeneite). Exemple : localiser une tumeur.';
'Split : division en quad-tree',0.01,0.3,0.06,'Seuil d homogeneite (ecart-type) : %.2f','Division recursive en 4 blocs tant que l ecart-type du bloc depasse le seuil. Chaque feuille du quad-tree est remplie par sa moyenne.';
'Merge : fusion de petites regions',0.01,0.3,0.06,'Tolerance de fusion : %.2f','On part de petits blocs (taille minimale) et on fusionne les blocs voisins dont les moyennes different de moins que la tolerance. Le resultat depend de l ordre de fusion.';
'Split and Merge',0.01,0.3,0.06,'Seuil et tolerance : %.2f','Split (quad-tree) puis Merge des feuilles voisines semblables : combine les avantages des deux methodes.';
'Dualite regions -> contours',NaN,0,0,'','Regions par Otsu, puis contours = bordure de chaque region (region - erosion), traces en rouge : illustre la dualite contours / regions.'};
case 9
M.ops = {
'Addition : img1 + img2',NaN,0,0,'','Somme : s = img1 + img2. En uint8, la somme sature a 255 (ici coupee a 1).';
'Soustraction : img1 - img2',NaN,0,0,'','Difference : d1 = img1 - img2. Les valeurs negatives sont ramenees a 0 (saturation).';
'Soustraction : img2 - img1',NaN,0,0,'','Difference : d2 = img2 - img1.';
'Difference absolue |img1 - img2|',NaN,0,0,'','Detection de changements entre deux images.';
'Melange (alpha)',0,1,0.5,'Alpha = %.2f (poids de img1)','s = alpha . img1 + (1 - alpha) . img2 : fondu entre deux images.';
'Multiplication : img1 . img2',NaN,0,0,'','Produit pixel a pixel : utile avec un masque binaire (0 / 1).';
'Maximum : max(img1,img2)',NaN,0,0,'','Garde le pixel le plus clair des deux images.';
'Minimum : min(img1,img2)',NaN,0,0,'','Garde le pixel le plus sombre des deux images.';
'Union (OU logique)',NaN,0,0,'','Sur images binaires : pixel = 1 si img1 = 1 OU img2 = 1 (images binarisees a 0.5 si besoin).';
'Intersection (ET logique)',NaN,0,0,'','Pixel = 1 si img1 = 1 ET img2 = 1.';
'Complementaire (NON img1)',NaN,0,0,'','Image binaire inversee (NON). Ne demande pas de 2eme image.';
'OU exclusif (XOR)',NaN,0,0,'','Pixel = 1 si exactement une des deux images vaut 1.';
'Superposition de contours (img2)',NaN,0,0,'','On calcule img3 = contour x 255, puis img4 = img1 + img3 avec saturation a 255 : le contour est dessine en blanc sur l image.'};
end
end
function P = modParam2(k,i)
% second parametre eventuel : {min, max, defaut, format} ou []
P = [];
switch k
    case 1
        if i == 25, P = {0.1,1,0.8,'Entree haute : %.2f'};
        elseif i == 26, P = {0.05,1,1,'Sortie haute : %.2f'};
        elseif i == 27, P = {200,255,245,'Seuil haut : %.0f / 255'}; end
    case 4
        if i == 25 || i == 26, P = {0.05,1,0.3,'Seuil haut T2 : %.2f x max'}; end
    case 8
        if i == 3, P = {0,1,0.7,'Seuil 2 (borne haute) : %.2f'};
        elseif i == 5, P = {0,1,0.31,'Seuil 2 : %.2f  (80/255 = 0.31)'};
        elseif any(i == [10 11 12]), P = {2,32,4,'Taille minimale de bloc : %.0f px'}; end
end
end
function s = cmdFor(k,i,n)
% commande correspondant a l operation (affichee dans le panneau d information)
s = ''; c = {};
switch k
    case 1
        c = {'B = rot90(A,-1);','B = rot90(A);','B = imrotate(A,angle);', ...
             'for i.. for j.. V(i,j) = img(i,n-j+1);','for i.. for j.. H(i,j) = img(m-i+1,j);', ...
             'B = imresize(A,echelle);','f = 255 - img;','img_gray = rgb2gray(ima);', ...
             'B = A + b;','B = a*(A-0.5) + 0.5;','b = sqrt(double(img));   ou   B = A.^gamma;', ...
             'B = histeq(A);   imhist(B);','B = (A-min(A(:))) / (max(A(:))-min(A(:)));', ...
             'seuil = graythresh(A);   B = im2bw(A,seuil);','B = A > seuil;','B = floor(A/pas)*pas;', ...
             'B = A(r1:r2,c1:c2);','(transformation affine : cisaillement)','imshow(img'');   (transposee)', ...
             'c = img*.2;','b = sqrt(double(img));','img_hsv = rgb2hsv(ima);', ...
             'img_ntsc = rgb2ntsc(ima);','B = imadjust(A);','B = imadjust(A,[bas haut],[0 1]);', ...
             'B = imadjust(A,[0 1],[0.8 1]);','if (A(i,j)<=5 | A(i,j)>=245) B(i,j) = 120; end'};
    case 2
        c = {'B = imnoise(A,''gaussian'',0,variance);','B = imnoise(A,''salt & pepper'',densite);', ...
             'B(rand(size(A)) < d) = 1;','B(rand(size(A)) < d) = 0;','B = imnoise(A,''speckle'',variance);', ...
             'B = imnoise(A,''poisson'');','B = A + a*(rand(size(A))-0.5);','B = A + a*sin(2*pi*f*X/largeur);'};
    case 3
        c = {sprintf('hm = fspecial(''average'',[%d %d]);   B = imfilter(C,hm);',n,n), ...
             sprintf('hg = fspecial(''gaussian'',[%d %d],sigma);   B = imfilter(C,hg);',n,n), ...
             sprintf('B = ordfilt2(A,%d,ones(%d,%d));   (mediane)',round((n*n+1)/2),n,n), ...
             sprintf('B = wiener2(A,[%d %d]);',n,n), ...
             sprintf('B = ordfilt2(A,1,ones(%d,%d));   (minimum)',n,n), ...
             sprintf('B = ordfilt2(A,%d,ones(%d,%d));   (maximum)',n*n,n,n), ...
             '(moyenne de min et max : ordfilt2 deux fois)','(tri des voisins : ordfilt2 / sort)','(exp de la moyenne des log : imfilter)', ...
             '(rapport de deux imfilter)','(rapport de deux imfilter)','(bilateral, implemente avec des boucles)', ...
             'B = imfilter(A,[0 -1 0; -1 5 -1; 0 -1 0]);','B = A + 1.5*(A - imfilter(A,fspecial(''gaussian'')));', ...
             sprintf('B = ordfilt2(A,k,ones(%d,%d));',n,n)};
    case 4
        c = {'Hx = fspecial(''sobel''); Hy = Hx''; Gx = conv2(a,Hx); Gy = conv2(a,Hy);', ...
             'd = edge(a,''prewitt'',''both'');','f = edge(a,''roberts'',''both'');', ...
             'B = conv2(a,H);   avec H = masque du Laplacien','B = edge(a,''log'');','B = edge(a,''canny'');', ...
             '(coins de Harris)','[L,n] = bwlabel(BW);','(k-moyennes)', ...
             'R = ima(:,:,1);','V = ima(:,:,2);','B = ima(:,:,3);', ...
             'img_hsv = rgb2hsv(ima);','img_hsv = rgb2hsv(ima);','img_hsv = rgb2hsv(ima);', ...
             'B = bitget(A,k);','(ecart-type local : stdfilt)','(LBP)', ...
             'Hx = fspecial(''sobel''); Gx = conv2(a,Hx);','Gy = conv2(a,Hx'');', ...
             'Norme = max(abs(Gx),abs(Gy)); Contour = Norme > 70;','(Kirsch : 8 masques par rotation, conv2)', ...
             'conv2(a,H) avec H1, H2 ou H3','(maxima locaux dans la direction du gradient)', ...
             '(hysteresis : seuils T1 et T2)','(hysteresis puis fermeture)', ...
             'img4 = img1 + img3; img4(img4>=255) = 255;', ...
             'd = edge(a,''sobel'',''both''); e = edge(a,''prewitt'',''both''); f = edge(a,''roberts'',''both'');'};
    case 5
        c = {'b=fft2(a); c=fftshift(b); d=abs(c); e=log(d); imagesc(e);'};
        c(2:11) = {'F = fftshift(fft2(a)); G = F.*H; b = real(ifft2(ifftshift(G)));'};
        c{12} = 'b=fft2(a); c=fftshift(b); d=abs(c); e=log(d); imagesc(e);';
    case 8
        c = {'if a(i,j) > seuil, res(i,j) = 1; else res(i,j) = 0; end','if a(i,j) < seuil, res(i,j) = 1; else res(i,j) = 0; end', ...
             'res = (a > seuil1) & (a < seuil2);','if (a(i,j)<90) res(i,j)=50; else res(i,j)=150; end', ...
             'if a(i,j)>=80, res2=50; elseif a(i,j)<60, res2=150; else res2=200; end', ...
             'seuil = graythresh(a);   b = im2bw(a,seuil);','(minimum de l histogramme entre les deux pics : imhist)','(seuil iteratif)', ...
             '(croissance de regions : germe + critere d homogeneite)','(split : quad-tree)','(merge : fusion)','(split and merge)',''};
    case 9
        c = {'s = img1 + img2;','d1 = img1 - img2;','d2 = img2 - img1;','D = abs(img1 - img2);','',  ...
             '','','','if cercle(i,j)==1 || rectangle(i,j)==1, D1(i,j) = 1; end   (union)', ...
             'if cercle(i,j)==1 & rectangle(i,j)==1, D2(i,j) = 1; end   (intersection)', ...
             'if cercle(i,j)==1, D3(i,j) = 0; else D3(i,j) = 1; end   (complementaire)','', ...
             'img3 = img2*255; img4 = img1 + img3; img4(img4>=255) = 255;'};
end
if i <= numel(c), s = c{i}; end
end


% =====================================================================
%  NAVIGATION / PANNEAU INFO
% =====================================================================
function cbTab(src,~,k)
H = guidata(src); H = switchTab(H,k); guidata(H.fig,H);
end

function H = switchTab(H,k)
for j = 1:numel(H.page)
    if j == k
        set(H.page{j},'Visible','on');
        set(H.side(j),'BackgroundColor',H.C.mod(j,:),'ForegroundColor',H.C.dark);
    else
        set(H.page{j},'Visible','off');
        set(H.side(j),'BackgroundColor',H.C.tint(j,:),'ForegroundColor',H.C.txt);
    end
end
set(H.pCtl,'HighlightColor',H.C.mod(k,:));
H.tab = k; updateInfo(H);
end

function cbOp(src,~,k)
H = guidata(src); setupParam(H,k);
if k == 3
    if opIdx(H,3) == 13, set(H.popSz3,'Enable','off'); else set(H.popSz3,'Enable','on'); end
end
updateInfo(H); autoApply(H,k);
end
function cbExtra(src,~,k)
H = guidata(src); updateInfo(H); autoApply(H,k);
end
function cbSld(src,~,k)
H = guidata(src); labelParam(H,k);
if k == 3, updateInfo(H); end
autoApply(H,k);
end
function cbSld2(src,~,k)
H = guidata(src); labelParam2(H,k); autoApply(H,k);
end
function cbSrc(src,~)
H = guidata(src); [~,nm] = getSource(H);
setStat(H,['Les operations s appliqueront sur : ' nm '.']);
autoApply(H,H.tab);
end

function autoApply(H,k)
% apercu en direct : recalcule le resultat quand on change un reglage
if isempty(H.S.orig) || get(H.chkAuto,'Value') ~= 1, return; end
i = opIdx(H,k);
if k == 8 && i == 9, return; end                       % croissance de regions : clic necessaire
if k == 9 && isempty(H.S.img2) && i ~= 11, return; end % 2eme image absente
cbApply(H.pop{k},[],k);
end

function cbKey(src,ev)
% raccourcis : Ctrl+Z annuler, Ctrl+S enregistrer, Ctrl+O ouvrir
H = guidata(src);
if any(strcmp(ev.Modifier,'control'))
    switch ev.Key
        case 'z', cbUndo(H.bUndo,[]);
        case 's', cbSave(H.bSave,[]);
        case 'o', cbLoad(H.bLoad,[]);
    end
end
end

function setupParam(H,k)
M = modDef(k); i = opIdx(H,k); row = M.ops(i,:);
if ~isempty(H.sld{k})
    if isnan(row{2})
        set(H.sld{k},'Enable','off','Visible','off'); set(H.lbl{k},'String','Pas de reglage pour cette operation.');
    else
        setSlider(H.sld{k},row{2},row{3},row{4}); set(H.sld{k},'Enable','on','Visible','on'); labelParam(H,k);
    end
end
if ~isempty(H.sld2{k})
    P = modParam2(k,i);
    if isempty(P)
        set(H.sld2{k},'Enable','off','Visible','off'); set(H.lbl2{k},'Visible','off');
    else
        setSlider(H.sld2{k},P{1},P{2},P{3}); set(H.sld2{k},'Enable','on','Visible','on');
        set(H.lbl2{k},'Visible','on'); labelParam2(H,k);
    end
end
end
function setSlider(h,a,b,v)
set(h,'Min',-1e6,'Max',1e6); set(h,'Value',v); set(h,'Min',a,'Max',b);
end
function labelParam(H,k)
M = modDef(k); i = opIdx(H,k); row = M.ops(i,:);
if ~isnan(row{2}), set(H.lbl{k},'String',sprintf(row{5},get(H.sld{k},'Value'))); end
end
function labelParam2(H,k)
P = modParam2(k,opIdx(H,k));
if ~isempty(P), set(H.lbl2{k},'String',sprintf(P{4},get(H.sld2{k},'Value'))); end
end
function n = sizeF(H)
n = 2*get(H.popSz3,'Value') + 1;
if opIdx(H,3) == 13, n = 3; end
end

function updateInfo(H)
k = H.tab; M = modDef(k); mn = modNames(); i = opIdx(H,k); n = 3;
if k == 3, n = sizeF(H); end
L = {['MODULE ' upper(mn{k}) '  >  ' upper(M.ops{i,1})]; ''; M.ops{i,6}};
cmd = cmdFor(k,i,n);
if ~isempty(cmd), L = [L; {''}; {['COMMANDE MATLAB : ' cmd]}]; end
if k == 3
    sg = 0;
    if i == 2 && ~isempty(H.sld{3}), sg = get(H.sld{3},'Value'); end
    L = [L; {''}; kernelLines(i,n,sg)];
elseif k == 6
    L = [L; {''}; seLines(get(H.popSE,'Value'),2*get(H.popSz6,'Value')+1)];
end
if H.simple, L = simpleInfo(H,k,i); end
set(H.info,'String',L);
end

function L = kernelLines(i,n,sg)
L = {sprintf('Taille du masque : %d x %d',n,n)}; K = [];
switch i
    case 1, L{end+1} = sprintf('Noyau : (1/%d) x matrice de 1',n^2); K = ones(n);
    case 2, L{end+1} = 'Noyau gaussien (somme = 1) :'; K = gaussK(n,sg);
    case 13, L{end+1} = 'Noyau (Laplacien) :'; K = [0 -1 0; -1 5 -1; 0 -1 0];
    case 14, L{end+1} = 'Image + 1.5 x (Image - Image lissee par un gaussien)';
    otherwise, L{end+1} = 'Pas de noyau lineaire : operation sur les valeurs du voisinage.';
end
if ~isempty(K) && size(K,1) <= 5
    for r = 1:size(K,1), L{end+1} = sprintf('%7.3f',K(r,:)); end
end
L = L(:);
end
function L = seLines(type,n)
SE = seMask(type,n); L = {sprintf('Element structurant %d x %d :',n,n)};
if n <= 7
    for r = 1:n, L{end+1} = sprintf('%d ',SE(r,:)); end
end
L = L(:);
end

% =====================================================================
%  BOUTONS GENERAUX
% =====================================================================
function A = readImg(fname)
% lit une image et la ramene a un double dans [0,1] (400 px max)
[A,map] = imread(fname);
if ndims(A) == 4, A = A(:,:,:,1); end
if ~isempty(map)
    A = idx2rgb(double(A)+1,map);
elseif isa(A,'uint16')
    A = double(A)/65535;
elseif islogical(A)
    A = double(A);
else
    A = double(A)/255;
end
if size(A,3) > 3, A = A(:,:,1:3); end
if size(A,3) == 2, A = A(:,:,1); end
mx = max(size(A,1),size(A,2));
if mx > 400, A = resizeImg(A,400/mx); end
A = min(max(A,0),1);
end

function cbLoad(src,~)
H = guidata(src);
[f,p] = uigetfile({'*.jpg;*.jpeg;*.png;*.bmp;*.tif;*.tiff;*.gif','Images'},'Choisir une image');
if isequal(f,0), return; end
try
    A = readImg(fullfile(p,f));
catch err
    setStat(H,['Erreur de lecture : ' err.message]); return;
end
installImage(H,A,'Chargement');
H = guidata(H.fig); openGuide(H);
setStat(H,['Etape 2 sur 4 : image "' f '" chargee. Suivez l assistant, ou choisissez un module a gauche.']);
end

function cbSample(src,~)
H = guidata(src);
installImage(H,sampleImage(),'Exemple');
H = guidata(H.fig); openGuide(H);
setStat(H,'Etape 2 sur 4 : image d exemple chargee. Suivez l assistant, ou choisissez un module (essayez Bruit puis Filtres).');
end

function installImage(H,A,opn)
S = newState(); S.img2 = H.S.img2;
S.orig = mk(A,[]); S.work = mk(A,[]); S.res = mk(A,[]); S.src = mk(A,[]);
S.opName = opn; S.srcName = 'Image originale';
H.S = S; guidata(H.fig,H); refresh(H);
end

function cbLoad2(src,~)
H = guidata(src);
[f,p] = uigetfile({'*.jpg;*.jpeg;*.png;*.bmp;*.tif;*.tiff;*.gif','Images'},'Choisir la 2eme image');
if isequal(f,0), return; end
try
    A = readImg(fullfile(p,f));
catch err
    setStat(H,['Erreur de lecture : ' err.message]); return;
end
H.S.img2 = A; guidata(H.fig,H); set(H.lblImg2,'String',f);
setStat(H,['2eme image chargee : ' f '. Elle sera redimensionnee a la taille de la source.']);
end

function cbSave(src,~)
H = guidata(src); if ~needImage(H), return; end
[f,p] = uiputfile({'*.png';'*.jpg';'*.bmp'},'Enregistrer l image Apres','resultat.png');
if isequal(f,0), return; end
imwrite(uint8(round(255*toRGB(H.S.res.img))),fullfile(p,f));
setStat(H,['Image enregistree : ' f]);
end

function cbZoom(src,~)
H = guidata(src); if ~needImage(H), return; end
S = H.S; f = figure('Name','Comparaison Avant / Apres','NumberTitle','off','Color',H.C.bg);
subplot(1,2,1); image(toRGB(S.src.img)); axis image off; title(['AVANT : ' S.srcName],'Color',H.C.txt);
subplot(1,2,2); image(toRGB(S.res.img)); axis image off; title(['APRES : ' S.opName],'Color',H.C.txt);
set(f,'Position',[60 80 1100 560]);
end

function cbValidate(src,~)
H = guidata(src); if ~needImage(H), return; end
S = H.S; S.hist{end+1} = S.work;
if numel(S.hist) > 20, S.hist(1) = []; end
S.work = S.res; H.S = S; guidata(H.fig,H); refresh(H);
setStat(H,['Etape 4 sur 4 : "' S.opName '" est maintenant votre image de travail. Bouton Assistant pour la suite, ou choisissez un module (source conseillee : Image de travail).']);
end

function cbUndo(src,~)
H = guidata(src); if ~needImage(H), return; end
S = H.S;
if isempty(S.hist), setStat(H,'Aucune validation a annuler.'); return; end
S.work = S.hist{end}; S.hist(end) = []; H.S = S; guidata(H.fig,H); refresh(H);
setStat(H,'Derniere validation annulee : l image de travail precedente est restauree.');
end

function cbReset(src,~)
H = guidata(src); if ~needImage(H), return; end
S = H.S; o = S.orig; S.work = o; S.res = o; S.src = o; S.hist = {};
S.opName = 'Reinitialisation'; S.srcName = 'Image originale';
H.S = S; guidata(H.fig,H); refresh(H);
setStat(H,'Image originale restauree (travail, resultat et historique reinitialises).');
end

function cbHelp(~,~)
t = {'MODE D EMPLOI RAPIDE','', ...
 'NOUVEAU : "Assistant" = choisissez votre usage (photo, medical, objets) : seuls les outils utiles s affichent. Il analyse ensuite l image et propose des solutions guidees.', ...
 'NOUVEAU : "Mode Simple / Expert" = operations en langage clair, ou toutes les operations.','', ...
 'Les 4 etapes (rappelees en haut a gauche) :', ...
 '  1. Charger une image (ou "Exemple" pour essayer tout de suite).', ...
 '  2. Choisir un module (barre laterale coloree) puis une operation.', ...
 '  3. Regarder le resultat (APRES). Il se met a jour tout seul quand vous changez un reglage', ...
 '     ("Apercu en direct" ; decochez pour ne calculer qu au clic).', ...
 '  4. Si le resultat vous plait : "Valider -> Travail". Sinon, essayez autre chose :', ...
 '     l image de travail n est PAS modifiee tant que vous ne validez pas.','', ...
 '"Appliquer sur" choisit la source : image de travail, image originale ou dernier resultat.', ...
 'Le bouton Valider devient vert quand il y a un resultat a valider.', ...
 'Le panneau d information explique l operation et donne la COMMANDE MATLAB equivalente.', ...
 'Le PSNR / MSE s affiche en bas des qu une image propre de reference existe (apres un bruit).','', ...
 'Pour tester les filtres : module Bruit (ajouter un bruit), puis module Filtres.', ...
 'Module Images 2 : chargez une 2eme image pour les operations arithmetiques et logiques.', ...
 'Segmentation > Croissance de regions : cliquez le germe sur l image AVANT.','', ...
 'Raccourcis : Ctrl+O ouvrir, Ctrl+S enregistrer, Ctrl+Z annuler la derniere validation.'};
msgbox(t,'Aide ImageLab');
end

% =====================================================================
%  EXECUTION D UNE OPERATION
% =====================================================================
function [s,nm] = getSource(H)
v = get(H.popSrc,'Value'); S = H.S;
switch v
    case 1, s = S.work; nm = 'Image de travail';
    case 2, s = S.orig; nm = 'Image originale';
    otherwise, s = S.res; nm = 'Dernier resultat';
end
end

function cbApply(src,~,k)
H = guidata(src); if ~needImage(H), return; end
[S,nm] = getSource(H); A = S.img; M = modDef(k);
i = opIdx(H,k); p = 0; p2 = 0;
if ~isempty(H.sld{k}) && strcmp(get(H.sld{k},'Enable'),'on'), p = get(H.sld{k},'Value'); end
if ~isempty(H.sld2{k}) && strcmp(get(H.sld2{k},'Enable'),'on'), p2 = get(H.sld2{k},'Value'); end
if k == 9 && isempty(H.S.img2) && i ~= 11
    setStat(H,'Chargez d abord la 2eme image (bouton "Charger la 2eme image").'); beep; return;
end
seed = [];
if k == 8 && i == 9, seed = askSeed(H,A); end
set(H.fig,'Pointer','watch'); drawnow;
try
    switch k
        case 1, [B,rm,ex] = opT(A,i,p,p2);
        case 2, [B,rm,ex] = opN(A,i,p);
        case 3, [B,rm,ex] = opF(A,i,sizeF(H),p);
        case 4, [B,rm,ex] = opX(A,i,p,p2);
        case 5, [B,rm,ex] = opS(A,i,p);
        case 6, [B,rm,ex] = opM(A,i,seMask(get(H.popSE,'Value'),2*get(H.popSz6,'Value')+1));
        case 7, [B,rm,ex] = opA(A,i,p);
        case 8, [B,rm,ex] = opG(A,i,p,p2,seed);
        case 9, [B,rm,ex] = opI(A,i,p,H.S.img2);
    end
catch err
    set(H.fig,'Pointer','arrow'); setStat(H,['Erreur : ' err.message]); return;
end
set(H.fig,'Pointer','arrow');
if isempty(B), setStat(H,ex); return; end
runOp(H,B,rm,S,nm,M.ops{i,1},ex);
end

function seed = askSeed(H,A)
[h,w,c] = size(A); %#ok<ASGLU>
setStat(H,'Cliquez sur l image AVANT pour placer le germe (Entree = centre de l image).');
seed = [round(h/2) round(w/2)];
try
    axes(H.axA); [x,y] = ginput(1);
    if ~isempty(x), seed = [min(max(round(y),1),h) min(max(round(x),1),w)]; end
catch %#ok<CTCH>
end
end

function runOp(H,B,rm,S,nm,opn,ex)
% rm : 0 = pas de reference ; 1 = garde la reference de la source ; 2 = reference = image propre de la source
ref = [];
switch rm
    case 1, ref = S.ref;
    case 2, ref = S.ref; if isempty(ref), ref = S.img; end
end
St = H.S; St.src = S; St.res = mk(min(max(B,0),1),ref); St.srcName = nm; St.opName = opn;
H.S = St; guidata(H.fig,H); refresh(H);
setStat(H,['Etape 3 sur 4 : ' opn ' sur "' nm '". ' ex ' Si le resultat vous plait : "Valider -> Travail".']);
end

function ok = needImage(H)
ok = ~isempty(H.S.orig);
if ~ok, setStat(H,'Chargez d abord une image (bouton Charger).'); beep; end
end
function setStat(H,msg)
set(H.txtStat,'String',['  ' msg]); drawnow;
end

% =====================================================================
%  AFFICHAGE
% =====================================================================
function refresh(H)
S = H.S; C = H.C; has = ~isempty(S.orig);
updateButtons(H);
if ~has
    blankAx(H.axA,C,{'1   Cliquez sur "Charger" ou "Exemple"','','2   Choisissez un module a gauche','','3   Reglez : le resultat apparait a droite','','4   "Valider" pour le garder'});
    blankAx(H.axB,C,'Le resultat s affichera ici');
    cla(H.hA); cla(H.hB); set([H.hA H.hB],'Visible','off'); blankAx(H.axO,C,''); blankAx(H.axW,C,'');
    set(H.stA,'String',''); set(H.stB,'String',''); set(H.txtMet,'String','');
    return;
end
showImg(H.axA,S.src.img,['AVANT : ' S.srcName],C,10);
showImg(H.axB,S.res.img,['APRES : ' S.opName],C,10);
showImg(H.axO,S.orig.img,'Originale',C,7);
showImg(H.axW,S.work.img,'Travail',C,7);
drawHist(H.hA,S.src.img,[0.66 0.66 0.63],C);
drawHist(H.hB,S.res.img,0.80*C.mod(H.tab,:),C);
set(H.stA,'String',statStr(S.src.img)); set(H.stB,'String',statStr(S.res.img));
m = metrics(S.res.ref,S.res.img); m0 = metrics(S.src.ref,S.src.img);
if isempty(m)
    set(H.txtMet,'String','  Qualite : ajoutez un bruit (module Bruit) pour mesurer le PSNR / MSE.');
else
    s = sprintf('  Qualite : PSNR %.2f dB (%s)    MSE %.5f    corr. %.3f',m(1),psnrWord(m(1)),m(2),m(3));
    if ~isempty(m0), s = [s sprintf('   [avant %.2f dB, gain %+.2f]',m0(1),m(1)-m0(1))]; end
    set(H.txtMet,'String',s);
end
end

function s = psnrWord(ps)
if ps >= 40, s = 'excellente';
elseif ps >= 30, s = 'bonne';
elseif ps >= 20, s = 'moyenne';
else s = 'faible'; end
end

function updateButtons(H)
% boutons actifs seulement quand une image est chargee ; couleurs = prochaine action conseillee
C = H.C; S = H.S; has = ~isempty(S.orig); names = {'1 Charger','2 Choisir','3 Regarder','4 Valider'};
if has, st = 'on'; else st = 'off'; end
set(H.needBtn,'Enable',st);
if has
    set(H.bLoad,'BackgroundColor',C.panel2); set(H.bSample,'BackgroundColor',C.panel2);
    pending = ~isequal(S.res.img,S.work.img);
    if pending
        set(H.bVal,'BackgroundColor',C.mod(3,:)); step = 3;
    else
        set(H.bVal,'BackgroundColor',C.panel2); step = 4;
        if any(strcmp(S.opName,{'Chargement','Exemple','Reinitialisation'})), step = 2; end
    end
else
    set(H.bLoad,'BackgroundColor',C.mod(1,:)); set(H.bSample,'BackgroundColor',C.mod(3,:));
    set(H.bVal,'BackgroundColor',C.panel2); step = 1;
end
names{step} = ['[ ' names{step} ' ]'];
set(H.txtSteps,'String',[names{1} '  >  ' names{2} '  >  ' names{3} '  >  ' names{4}]);
end

function blankAx(ax,C,msg)
cla(ax); set(ax,'XLim',[0 1],'YLim',[0 1],'XTick',[],'YTick',[],'Color',C.panel,'XColor',C.panel2,'YColor',C.panel2,'Box','on');
if ~isempty(msg)
    text(0.5,0.5,msg,'Parent',ax,'HorizontalAlignment','center','Color',C.muted,'FontSize',12);
end
set(get(ax,'Title'),'String','');
end

function showImg(ax,A,t,C,fs)
cla(ax); image(toRGB(A),'Parent',ax); axis(ax,'image');
set(ax,'XTick',[],'YTick',[],'Color',C.panel,'XColor',C.panel2,'YColor',C.panel2,'Box','on');
set(get(ax,'Title'),'String',t,'Color',C.txt,'FontWeight','bold','FontSize',fs);
end

function drawHist(ax,A,col,C)
g = round(min(max(toGray(A),0),1)*255); n = histc(g(:),0:255);
cla(ax); bar(ax,0:255,n,1,'FaceColor',col,'EdgeColor',col);
set(ax,'Visible','on','XTickMode','auto','YTickMode','auto','XLim',[-1 256],'Color',C.panel,'XColor',C.muted,'YColor',C.muted,'FontSize',7);
set(get(ax,'Title'),'String','Histogramme (niveaux de gris)','Color',C.txt,'FontSize',8);
end

function s = statStr(A)
g = toGray(A); [h,w,c] = size(A);
n = histc(round(min(max(g(:),0),1)*255),0:255); pr = n/sum(n); pr = pr(pr > 0);
s = sprintf('%dx%d    moy %.2f    ecart-type %.2f    entropie %.1f',w,h,mean(g(:)),std(g(:)),-sum(pr.*log2(pr))); %#ok<NASGU>
if c == 1, s = [s '    (gris)']; end
end

% =====================================================================
%  MODULE 1 : TRANSFORMATIONS
% =====================================================================
function [B,rm,ex] = opT(A,i,p,p2)
rm = 0; ex = ''; [h,w,c] = size(A);
switch i
    case 1, B = rotCh(A,-1);
    case 2, B = rotCh(A,1);
    case 3, B = rotLibre(A,p);
    case 4, B = A(:,end:-1:1,:);
    case 5, B = A(end:-1:1,:,:);
    case 6, B = resizeImg(A,p);
    case 7, B = 1 - A;
    case 8
        if c == 1, B = []; ex = 'L image est deja en niveaux de gris.'; return; end
        B = [];
        if hasTB()
            try
                B = double(rgb2gray(A));
            catch
                B = [];
            end
        end
        if isempty(B), B = toGray(A); end
    case 9, B = A + p;
    case 10, B = (A - 0.5)*p + 0.5;
    case 11, B = min(max(A,0),1).^p;
    case 12, B = histEq(A);
    case 13, lo = min(A(:)); hi = max(A(:)); B = (A - lo)/(hi - lo + eps);
    case 14, g = toGray(A); B = double(g > otsuThr(g));
    case 15, g = toGray(A); B = double(g > p);
    case 16, L = max(2,round(p)); B = round(A*(L-1))/(L-1); rm = 2;
    case 17
        f = p/100; nh = max(2,round(h*f)); nw = max(2,round(w*f));
        r1 = floor((h-nh)/2)+1; c1 = floor((w-nw)/2)+1;
        B = A(r1:r1+nh-1,c1:c1+nw-1,:);
    case 18
        [X,Y] = meshgrid(1:w,1:h); cy = (h+1)/2; Xs = X - p*(Y-cy); B = zeros(h,w,c);
        for k = 1:c, B(:,:,k) = interp2(X,Y,A(:,:,k),Xs,Y,'linear',0); end
    case 19
        B = zeros(w,h,c);
        for k = 1:c, B(:,:,k) = A(:,:,k).'; end
    case 20, B = A*p;
    case 21, B = sqrt(max(A,0));
    case 22
        if c < 3, B = []; ex = 'Image en niveaux de gris : pas d espace HSV.'; return; end
        B = rgb2hsv(A);
    case 23
        if c < 3, B = []; ex = 'Image en niveaux de gris : pas d espace NTSC.'; return; end
        B = [];
        if hasTB()
            try
                B = double(rgb2ntsc(A));
            catch
                B = [];
            end
        end
        if isempty(B), B = ntscOf(A); end
    case 24, B = adjustImg(A,[],[],0,1);
    case 25, B = adjustImg(A,p,max(p2,p+0.01),0,1);
    case 26, B = adjustImg(A,0,1,p,max(p2,p+0.01));
    case 27
        lo = p/255; hi = p2/255; B = A; B(A <= lo | A >= hi) = 120/255;
        ex = 'Valeurs extremes remplacees par 120.';
end
end

function B = ntscOf(A)
T = [0.299 0.587 0.114; 0.596 -0.274 -0.322; 0.211 -0.523 0.312];
B = zeros(size(A));
for k = 1:3, B(:,:,k) = T(k,1)*A(:,:,1) + T(k,2)*A(:,:,2) + T(k,3)*A(:,:,3); end
end

function B = adjustImg(A,lo,hi,olo,ohi)
% equivalent de imadjust : [lo hi] -> [olo ohi] ; lo vide = automatique (percentiles 1 % et 99 %)
B = zeros(size(A));
for k = 1:size(A,3)
    ch = A(:,:,k); l = lo; hh = hi;
    if isempty(l)
        s = sort(ch(:)); N = numel(s); l = s(max(1,round(0.01*N))); hh = s(min(N,round(0.99*N)));
        if hh <= l, l = min(ch(:)); hh = max(ch(:)); end
        if hh <= l, hh = l + 1e-3; end
    end
    done = false;
    if hasTB()
        try
            if isempty(lo), B(:,:,k) = double(imadjust(ch)); else B(:,:,k) = double(imadjust(ch,[l hh],[olo ohi])); end
            done = true;
        catch
            done = false;
        end
    end
    if ~done
        t = min(max((ch - l)/(hh - l),0),1); B(:,:,k) = olo + t*(ohi - olo);
    end
end
end

function B = rotCh(A,k)
for c = size(A,3):-1:1, B(:,:,c) = rot90(A(:,:,c),k); end
end
function B = rotLibre(A,ang)
[h,w,c] = size(A); th = ang*pi/180; [X,Y] = meshgrid(1:w,1:h); cx = (w+1)/2; cy = (h+1)/2;
Xr = (X-cx)*cos(th) + (Y-cy)*sin(th) + cx; Yr = -(X-cx)*sin(th) + (Y-cy)*cos(th) + cy;
B = zeros(h,w,c);
for k = 1:c, B(:,:,k) = interp2(X,Y,A(:,:,k),Xr,Yr,'linear',0); end
end
function B = resizeImg(A,s)
[h,w,c] = size(A); nh = max(2,round(h*s)); nw = max(2,round(w*s));
[X,Y] = meshgrid(linspace(1,w,nw),linspace(1,h,nh)); B = zeros(nh,nw,c);
for k = 1:c, B(:,:,k) = interp2(A(:,:,k),X,Y,'linear'); end
end
function B = histEq(A)
B = zeros(size(A));
for k = 1:size(A,3)
    done = false;
    if hasTB()
        try
            B(:,:,k) = double(histeq(min(max(A(:,:,k),0),1))); done = true;
        catch
            done = false;
        end
    end
    if ~done
        g = round(min(max(A(:,:,k),0),1)*255); n = histc(g(:),0:255); n = n(:); cdf = cumsum(n)/sum(n);
        cmin = cdf(find(n > 0,1)); lut = (cdf - cmin)/(1 - cmin + eps); B(:,:,k) = lut(g + 1);
    end
end
B = min(max(B,0),1);
end
function t = otsuThr(g)
n = histc(round(min(max(g(:),0),1)*255),0:255); n = n(:);
pr = n/sum(n); wgt = cumsum(pr); mu = cumsum(pr.*(0:255)'); muT = mu(end);
sb = (muT*wgt - mu).^2./(wgt.*(1-wgt) + eps); [~,idx] = max(sb); t = (idx-1)/255;
end

% =====================================================================
%  MODULE 2 : BRUITS
% =====================================================================
function [B,rm,ex] = opN(A,i,p)
B = addNoise(A,i,p); rm = 2; ex = 'Image propre gardee en reference (PSNR/MSE).';
end
function B = addNoise(A,type,p)
[h,w,c] = size(A);
if hasTB() && any(type == [1 2 5])
    try
        switch type
            case 1, B = double(imnoise(A,'gaussian',0,p^2));
            case 2, B = double(imnoise(A,'salt & pepper',p/100));
            case 5, B = double(imnoise(A,'speckle',p));
        end
        B = min(max(B,0),1); return;
    catch
    end
end
switch type
    case 1, B = A + p*randn(size(A));
    case 2
        d = p/100; R = rand(h,w); B = A;
        for k = 1:c, t = B(:,:,k); t(R < d/2) = 0; t(R >= d/2 & R < d) = 1; B(:,:,k) = t; end
    case 3
        R = rand(h,w); B = A;
        for k = 1:c, t = B(:,:,k); t(R < p/100) = 1; B(:,:,k) = t; end
    case 4
        R = rand(h,w); B = A;
        for k = 1:c, t = B(:,:,k); t(R < p/100) = 0; B(:,:,k) = t; end
    case 5, B = A + A.*(sqrt(12*p)*(rand(size(A)) - 0.5));
    case 6, B = A + sqrt(max(A,0)*p*0.5).*randn(size(A));
    case 7, B = A + sqrt(12)*p*(rand(size(A)) - 0.5);
    case 8
        [X,Y] = meshgrid(1:w,1:h); pat = p*(0.7*sin(2*pi*16*X/w) + 0.5*sin(2*pi*(6*X/w + 9*Y/h)));
        B = A + repmat(pat,[1 1 c]);
end
B = min(max(B,0),1);
end

% =====================================================================
%  MODULE 3 : FILTRES
% =====================================================================
function [B,rm,ex] = opF(A,i,n,sp)
if i == 13, n = 3; end
B = applyFilter(A,i,n,sp); rm = 1; ex = sprintf('Masque %dx%d.',n,n);
if i == 2, ex = sprintf('Masque %dx%d, sigma = %.2f.',n,n,sp); end
if i == 15, ex = sprintf('Masque %dx%d, rang k = %d.',n,n,min(max(round(sp),1),n*n)); end
end
function B = applyFilter(A,i,n,sp)
if nargin < 4, sp = 0; end
if i == 13, n = 3; end
B = zeros(size(A));
for k = 1:size(A,3), B(:,:,k) = filt2D(A(:,:,k),i,n,sp); end
B = min(max(B,0),1);
end

function B = filt2D(A,i,n,sp)
if nargin < 4, sp = 0; end
[h,w] = size(A); p = floor(n/2); e0 = 1e-3; B = [];
if hasTB() && any(i == [1 2 3 5 6 15])
    try
        switch i
            case 1, B = double(imfilter(A,fspecial('average',[n n]),'replicate'));
            case 2, B = double(imfilter(A,fspecial('gaussian',[n n],gSig(n,sp)),'replicate'));
            case 3, B = double(ordfilt2(A,round((n*n+1)/2),ones(n),'symmetric'));
            case 5, B = double(ordfilt2(A,1,ones(n),'symmetric'));
            case 6, B = double(ordfilt2(A,n*n,ones(n),'symmetric'));
            case 15, B = double(ordfilt2(A,min(max(round(sp),1),n*n),ones(n),'symmetric'));
        end
    catch
        B = [];
    end
    if ~isempty(B), return; end
end
P = padRep(A,p);
switch i
    case 1, B = conv2(P,ones(n)/n^2,'valid');
    case 2, B = conv2(P,gaussK(n,sp),'valid');
    case {3,5,6,7,8,15}
        Sk = zeros(h,w,n*n,'single'); idx = 0;
        for dy = 0:n-1
            for dx = 0:n-1
                idx = idx + 1; Sk(:,:,idx) = P(1+dy:h+dy,1+dx:w+dx);
            end
        end
        switch i
            case 3, B = double(median(Sk,3));
            case 5, B = double(min(Sk,[],3));
            case 6, B = double(max(Sk,[],3));
            case 7, B = double(min(Sk,[],3) + max(Sk,[],3))/2;
            case 8
                Ss = sort(Sk,3); t = floor(0.2*n*n); B = double(mean(Ss(:,:,t+1:end-t),3));
            case 15
                Ss = sort(Sk,3); B = double(Ss(:,:,min(max(round(sp),1),n*n)));
        end
    case 4
        K = ones(n)/n^2; mu = conv2(P,K,'valid'); m2 = conv2(P.^2,K,'valid');
        v = max(m2 - mu.^2,0); nv = mean(v(:));
        B = mu + (max(v - nv,0)./(max(v,nv) + eps)).*(A - mu);
    case 9, B = exp(conv2(log(P + e0),ones(n)/n^2,'valid')) - e0;
    case 10, B = conv2((P + e0).^2.5,ones(n),'valid')./conv2((P + e0).^1.5,ones(n),'valid');
    case 11, B = conv2((P + e0).^(-0.5),ones(n),'valid')./conv2((P + e0).^(-1.5),ones(n),'valid');
    case 12
        ss = n/3; sr = 0.1; num = zeros(h,w); den = zeros(h,w);
        for dy = 0:n-1
            for dx = 0:n-1
                Q = P(1+dy:h+dy,1+dx:w+dx);
                wg = exp(-((dy-p)^2 + (dx-p)^2)/(2*ss^2)).*exp(-(Q - A).^2/(2*sr^2));
                num = num + wg.*Q; den = den + wg;
            end
        end
        B = num./den;
    case 13, B = conv2(P,[0 -1 0; -1 5 -1; 0 -1 0],'valid');
    case 14, B = A + 1.5*(A - conv2(P,gaussK(n,0),'valid'));
end
end
function s = gSig(n,sp)
s = sp; if s <= 0, s = max(n/6,0.5); end
end
function K = gaussK(n,sp)
if nargin < 2, sp = 0; end
r = -(n-1)/2:(n-1)/2; [X,Y] = meshgrid(r,r); s = gSig(n,sp);
K = exp(-(X.^2 + Y.^2)/(2*s^2)); K = K/sum(K(:));
end
function P = padRep(A,p)
[h,w] = size(A); P = A([ones(1,p) 1:h h*ones(1,p)],[ones(1,p) 1:w w*ones(1,p)]);
end

function cbBest(src,~)
H = guidata(src); if ~needImage(H), return; end
[S,nm] = getSource(H);
if isempty(S.ref) || ~isequal(size(toGray(S.ref)),size(toGray(S.img)))
    msg = ['La source "' nm '" n a pas d image propre de reference. Ajoutez un bruit (module Bruit), puis choisissez la source "Dernier resultat" (ou validez-le).'];
    setStat(H,msg); msgbox(msg,'Information'); return;
end
M = modDef(3); cand = [1 2 3 4 7 8 9 12 10 11]; sz = [3 5 7];
ref = toGray(S.ref); noisy = toGray(S.img);
R = zeros(1+numel(cand)*numel(sz),5); R(1,:) = [0 0 metrics(ref,noisy)];
wb = waitbar(0,'Test des filtres...'); row = 1; tot = numel(cand)*numel(sz);
set(H.fig,'Pointer','watch');
for a = 1:numel(cand)
    for b = 1:numel(sz)
        row = row + 1; mt = metrics(ref,min(max(filt2D(noisy,cand(a),sz(b)),0),1));
        R(row,:) = [cand(a) sz(b) mt]; waitbar((row-1)/tot,wb);
    end
end
set(H.fig,'Pointer','arrow'); close(wb);
[tmp,ord] = sort(R(:,3),'descend'); R = R(ord,:); %#ok<ASGLU>
D = cell(size(R,1),6);
for k = 1:size(R,1)
    if R(k,1) == 0, fnm = 'Aucun filtre (image bruitee)'; sx = '-';
    else fnm = M.ops{R(k,1),1}; sx = sprintf('%dx%d',R(k,2),R(k,2)); end
    D(k,:) = {sprintf('%d',k),fnm,sx,sprintf('%.2f',R(k,3)),sprintf('%.5f',R(k,4)),sprintf('%.4f',R(k,5))};
end
base = R(R(:,1) == 0,3);
if R(1,1) == 0
    verdict = 'Aucun filtre teste n ameliore l image.';
else
    verdict = sprintf('Meilleur : %s %dx%d (PSNR %.2f dB, gain %+.2f dB)',M.ops{R(1,1),1},R(1,2),R(1,2),R(1,3),R(1,3)-base);
end
f = figure('Name','Classement des filtres','NumberTitle','off','MenuBar','none', ...
    'Position',[200 130 700 560],'Color',H.C.cream);
uitable('Parent',f,'Units','normalized','Position',[0.03 0.12 0.94 0.85],'Data',D, ...
    'ColumnName',{'Rang','Filtre','Masque','PSNR (dB)','MSE','Correl.'},'RowName',[], ...
    'ColumnWidth',{40 230 60 80 90 80});
uicontrol('Parent',f,'Style','text','Units','normalized','Position',[0.03 0.01 0.94 0.08], ...
    'String',verdict,'FontSize',11,'FontWeight','bold','BackgroundColor',H.C.cream);
Li = {'CLASSEMENT DES FILTRES';verdict;'';'Plus le PSNR est grand, plus l image est proche de l originale.';''};
for k = 1:min(6,size(D,1)), Li{end+1} = sprintf('%s. %s %s : %s dB',D{k,1},D{k,2},D{k,3},D{k,4}); end %#ok<AGROW>
set(H.info,'String',Li(:)); setStat(H,verdict);
if R(1,1) ~= 0
    r = questdlg(['Appliquer ' M.ops{R(1,1),1} ' ' sprintf('%dx%d',R(1,2),R(1,2)) ' ?'],'Meilleur filtre','Oui','Non','Oui');
    if strcmp(r,'Oui')
        B = applyFilter(S.img,R(1,1),R(1,2));
        runOp(H,B,1,S,nm,[M.ops{R(1,1),1} ' (meilleur filtre)'],sprintf('Masque %dx%d.',R(1,2),R(1,2)));
    end
end
end

function cbMatrix(src,~)
H = guidata(src); if ~needImage(H), return; end
[S,nm] = getSource(H); %#ok<ASGLU>
g0 = S.ref; if isempty(g0), g0 = S.img; end
g = toGray(g0); NM = modDef(2); FM = modDef(3);
fl = [1 2 3 4 7 8 9 12]; nn = size(NM.ops,1); T = zeros(nn,numel(fl)+1);
wb = waitbar(0,'Matrice bruit x filtre...');
for a = 1:nn
    nz = addNoise(g,a,NM.ops{a,4}); m = metrics(g,nz); T(a,1) = m(1);
    for b = 1:numel(fl)
        m = metrics(g,min(max(filt2D(nz,fl(b),3),0),1)); T(a,b+1) = m(1);
    end
    waitbar(a/nn,wb);
end
close(wb);
D = cell(nn,numel(fl)+3); Li = {'MATRICE BRUIT x FILTRE (PSNR, masque 3x3)';''};
for a = 1:nn
    [mx,ib] = max(T(a,2:end)); D{a,1} = NM.ops{a,1};
    for b = 1:numel(fl)+1, D{a,1+b} = sprintf('%.1f',T(a,b)); end
    D{a,end} = FM.ops{fl(ib),1};
    Li{end+1} = sprintf('%s -> %s (%+.1f dB)',NM.ops{a,1},FM.ops{fl(ib),1},mx-T(a,1)); %#ok<AGROW>
end
cn = {'Bruit','Sans filtre'}; for b = 1:numel(fl), cn{end+1} = FM.ops{fl(b),1}; end %#ok<AGROW>
cn{end+1} = 'MEILLEUR';
f = figure('Name','Matrice bruit x filtre','NumberTitle','off','MenuBar','none', ...
    'Position',[120 140 1100 360],'Color',H.C.cream);
uitable('Parent',f,'Units','normalized','Position',[0.02 0.05 0.96 0.90],'Data',D,'ColumnName',cn,'RowName',[], ...
    'ColumnWidth',{140 70 70 70 70 70 85 85 85 85 190});
set(H.info,'String',Li(:)); setStat(H,'Matrice calculee : le filtre gagnant change selon le bruit !');
end

% =====================================================================
%  MODULE 4 : EXTRACTION
% =====================================================================
function [B,rm,ex] = opX(A,i,p,p2)
rm = 0; ex = '';
switch i
    case {1,2,3,4,5}, B = edgeOp(A,i,p);
    case 6, B = cannyOp(A,p);
    case 7, [B,n] = harrisOp(A,p); ex = sprintf('%d coins detectes.',n);
    case 8
        [B,n,ar] = objectsOp(A,round(p));
        if n == 0, ex = 'Aucun objet assez grand.'; else ex = sprintf('%d objets, surface moyenne %.0f px, plus grand %d px.',n,mean(ar),max(ar)); end
    case 9, B = kmeansOp(A,round(p));
    case {10,11,12}
        if size(A,3) < 3, B = []; ex = 'Image en niveaux de gris : pas de canaux couleur.'; return; end
        B = A(:,:,i-9);
    case {13,14,15}
        if size(A,3) < 3, B = []; ex = 'Image en niveaux de gris : pas d espace HSV.'; return; end
        Hs = rgb2hsv(A); B = Hs(:,:,i-12);
    case 16, gi = uint8(round(255*toGray(A))); B = double(bitget(gi,round(p)));
    case 17
        g = toGray(A); m = filt2D(g,1,7); s = sqrt(max(filt2D(g.^2,1,7) - m.^2,0)); B = s/(max(s(:)) + eps);
    case 18, B = lbpOp(A);
    case 19
        [gx,gy] = sobelXY(toGray(A)); B = abs(gx)/(max(abs(gx(:))) + eps); %#ok<NASGU>
    case 20
        [gx,gy] = sobelXY(toGray(A)); B = abs(gy)/(max(abs(gy(:))) + eps); %#ok<ASGLU>
    case 21
        [gx,gy] = sobelXY(toGray(A)*255); nm = max(abs(gx),abs(gy));
        if p > 0
            B = double(nm > p); ex = sprintf('%.1f %% des pixels sont des contours.',100*mean(B(:)));
        else
            B = nm/(max(nm(:)) + eps);
        end
    case 22, B = kirschOp(toGray(A),p);
    case 23, B = lapMaskOp(toGray(A),round(p));
    case 24
        [mag,nms] = nmsGrad(toGray(A)); B = double(nms & mag >= p*max(mag(:)));
    case 25, B = hystEdges(toGray(A),p,p2);
    case 26
        Bh = hystEdges(toGray(A),p,p2); Bd = conv2(Bh,ones(3),'same') > 0;
        Be = conv2(double(Bd),ones(3),'same') == 9; B = double(Be | Bh > 0);
    case 27
        e = edgeOp(toGray(A),1,max(p,0.01)); B = min(toRGB(A) + repmat(double(e > 0),[1 1 3]),1);
    case 28
        names = {'sobel','prewitt','roberts'}; m = min(max(round(p),1),3); g = toGray(A); B = [];
        if hasTB()
            try
                B = double(edge(g,names{m},'both')); ex = 'Commande edge de la toolbox.';
            catch
                B = [];
            end
        end
        if isempty(B), B = edgeOp(g,m,0.2); ex = 'Equivalent maison (seuil 0.2).'; end
end
end

function [gx,gy] = sobelXY(g)
P = padRep(g,1); K = [-1 0 1; -2 0 2; -1 0 1]; gx = conv2(P,K,'valid'); gy = conv2(P,K','valid');
end
function B = kirschOp(g,thr)
P = padRep(g,1); ring = [1 4 7 8 9 6 3 2]; vals = [-5 -5 -5 3 3 3 3 3]; mag = zeros(size(g));
for r = 0:7
    K = zeros(3); K(ring) = circshift(vals,[0 r]); mag = max(mag,conv2(P,K,'valid'));
end
mag = mag/(max(mag(:)) + eps);
if thr > 0, B = double(mag > thr); else B = mag; end
end
function B = lapMaskOp(g,m)
Ks = {[0 -1 0; -1 4 -1; 0 -1 0], [-1 -1 -1; -1 8 -1; -1 -1 -1], [1 -2 1; -2 4 -2; 1 -2 1]};
m = min(max(m,1),3); R = abs(conv2(padRep(g,1),Ks{m},'valid')); B = R/(max(R(:)) + eps);
end
function [mag,nms] = nmsGrad(g)
[h,w] = size(g); [gx,gy] = sobelXY(g); mag = sqrt(gx.^2 + gy.^2); ang = mod(atan2(gy,gx)*180/pi,180);
M1 = padRep(mag,1);
E = M1(2:h+1,3:w+2); W = M1(2:h+1,1:w); N = M1(1:h,2:w+1); Sx = M1(3:h+2,2:w+1);
NE = M1(1:h,3:w+2); SW = M1(3:h+2,1:w); NW = M1(1:h,1:w); SE = M1(3:h+2,3:w+2);
d1 = ang < 22.5 | ang >= 157.5; d2 = ang >= 22.5 & ang < 67.5;
d3 = ang >= 67.5 & ang < 112.5; d4 = ang >= 112.5 & ang < 157.5;
nms = (d1 & mag >= E & mag >= W) | (d2 & mag >= SE & mag >= NW) | (d3 & mag >= N & mag >= Sx) | (d4 & mag >= NE & mag >= SW);
end
function B = hystEdges(g,t1,t2)
[gx,gy] = sobelXY(g); mag = sqrt(gx.^2 + gy.^2); mag = mag/(max(mag(:)) + eps);
lo = min(t1,t2); hi = max(t1,t2); strong = mag >= hi; weak = mag >= lo;
for it = 1:80
    ns = weak & (conv2(double(strong),ones(3),'same') > 0);
    if nnz(ns) == nnz(strong), break; end
    strong = ns;
end
B = double(strong);
end

function B = edgeOp(A,i,thr)
g = toGray(A); [h,w] = size(g);
switch i
    case 1, mag = gradMag(g,[-1 0 1; -2 0 2; -1 0 1]);
    case 2, mag = gradMag(g,[-1 0 1; -1 0 1; -1 0 1]);
    case 3
        P = g([1:h h],[1:w w]);
        mag = sqrt(conv2(P,[-1 0; 0 1],'valid').^2 + conv2(P,[0 -1; 1 0],'valid').^2);
    case 4, mag = abs(conv2(padRep(g,1),[0 1 0; 1 -4 1; 0 1 0],'valid'));
    case 5
        s = 1.4; r = -4:4; [X,Y] = meshgrid(r,r); R2 = X.^2 + Y.^2;
        K = ((R2 - 2*s^2)/s^4).*exp(-R2/(2*s^2)); K = K - mean(K(:));
        Lg = conv2(padRep(g,4),K,'valid');
        dv = abs(Lg - Lg([2:h h],:)); dh = abs(Lg - Lg(:,[2:w w]));
        zc = (Lg.*Lg([2:h h],:) < 0) | (Lg.*Lg(:,[2:w w]) < 0);
        sl = max(dv,dh); B = double(zc & sl > thr*max(sl(:))); return;
end
mag = mag/(max(mag(:)) + eps);
if thr > 0, B = double(mag > thr); else B = mag; end
end
function mag = gradMag(g,K)
P = padRep(g,1); mag = sqrt(conv2(P,K,'valid').^2 + conv2(P,K','valid').^2);
end

function B = cannyOp(A,t)
g = filt2D(toGray(A),2,5); [mag,nms] = nmsGrad(g);
hi = t*max(mag(:)); lo = 0.4*hi; strong = nms & mag >= hi; weak = nms & mag >= lo;
for it = 1:4, strong = weak & (conv2(double(strong),ones(3),'same') > 0); end
B = double(strong);
end

function [B,n] = harrisOp(A,thr)
g = toGray(A); P = padRep(g,1);
Ix = conv2(P,[-1 0 1; -2 0 2; -1 0 1],'valid'); Iy = conv2(P,[-1 -2 -1; 0 0 0; 1 2 1],'valid');
Sxx = filt2D(Ix.^2,2,5); Syy = filt2D(Iy.^2,2,5); Sxy = filt2D(Ix.*Iy,2,5);
R = (Sxx.*Syy - Sxy.^2) - 0.04*(Sxx + Syy).^2;
cand = R > thr*max(R(:)); pk = cand & (R >= filt2D(R,6,5)); n = sum(pk(:));
mk5 = conv2(double(pk),ones(5),'same') > 0;
B = toRGB(A); r = B(:,:,1); gg = B(:,:,2); bb = B(:,:,3);
r(mk5) = 1; gg(mk5) = 0.1; bb(mk5) = 0.1; B = cat(3,r,gg,bb);
end

function [B,num,areas] = objectsOp(A,minArea)
g = toGray(A); BW = g > otsuThr(g); if mean(BW(:)) > 0.5, BW = ~BW; end
[L,num] = labelCC(BW); areas = []; [h,w] = size(g);
if num > 0
    cnt = histc(L(:),0:num); keep = find(cnt(2:end) >= minArea);
    lut = zeros(1,num); lut(keep) = 1:numel(keep);
    msk = L > 0; L2 = zeros(h,w); L2(msk) = lut(L(msk)); L = L2; num = numel(keep);
    areas = cnt(keep+1);
end
B = zeros(h,w,3);
if num > 0
    cm = hsv(num); cm = cm(randperm(num),:); msk = L > 0;
    for k = 1:3, ch = zeros(h,w); ch(msk) = cm(L(msk),k); B(:,:,k) = ch; end
end
end

function [L,num] = labelCC(BW)
[h,w] = size(BW); Lp = zeros(h+1,w+2); Bp = false(h+1,w+2); Bp(2:h+1,2:w+1) = BW;
par = zeros(1,ceil(h*w/2)+2); n = 0;
for i = 2:h+1
    for j = 2:w+1
        if Bp(i,j)
            nb = [Lp(i-1,j-1) Lp(i-1,j) Lp(i-1,j+1) Lp(i,j-1)]; nb = nb(nb > 0);
            if isempty(nb)
                n = n + 1; par(n) = n; Lp(i,j) = n;
            else
                rt = zeros(1,numel(nb));
                for q = 1:numel(nb), rt(q) = ufRoot(par,nb(q)); end
                m = min(rt); Lp(i,j) = m;
                for q = 1:numel(rt), par(rt(q)) = m; end
            end
        end
    end
end
L = zeros(h,w); num = 0;
if n > 0
    lut = zeros(1,n);
    for k = 1:n, lut(k) = ufRoot(par,k); end
    [u,tmp,ix] = unique(lut); newlab = ix(:)'; num = numel(u); %#ok<ASGLU>
    core = Lp(2:h+1,2:w+1); msk = core > 0; L(msk) = newlab(core(msk));
end
end
function r = ufRoot(par,x)
r = x; while par(r) ~= r, r = par(r); end
end

function B = kmeansOp(A,k)
g = toGray(A); gi = round(min(max(g,0),1)*255); hs = histc(gi(:),0:255); hs = hs(:); x = (0:255)'/255;
cen = linspace(min(gi(:)),max(gi(:)),k)'/255;
for it = 1:30
    [tmp,lab] = min(abs(bsxfun(@minus,x,cen')),[],2); %#ok<ASGLU>
    for c = 1:k
        mm = lab == c;
        if sum(hs(mm)) > 0, cen(c) = sum(x(mm).*hs(mm))/sum(hs(mm)); end
    end
end
[tmp,lab] = min(abs(bsxfun(@minus,x,cen')),[],2); %#ok<ASGLU>
[tmp,ord] = sort(cen); rk = zeros(k,1); rk(ord) = 1:k; %#ok<ASGLU>
cm = hsv(k+1); cm = cm(1:k,:); B = idx2rgb(rk(lab(gi+1)),cm);
end
function B = idx2rgb(X,cm)
[h,w] = size(X); B = zeros(h,w,3);
for k = 1:3, B(:,:,k) = reshape(cm(X(:),k),h,w); end
end

function B = lbpOp(A)
g = toGray(A); [h,w] = size(g); P = padRep(g,1); code = zeros(h,w);
off = [-1 -1; -1 0; -1 1; 0 1; 1 1; 1 0; 1 -1; 0 -1];
for k = 1:8
    nb = P(2+off(k,1):h+1+off(k,1),2+off(k,2):w+1+off(k,2)); code = code + (nb >= g)*2^(k-1);
end
B = code/255;
end

% =====================================================================
%  MODULE 5 : SPECTRE (FOURIER)
% =====================================================================
function [B,rm,ex] = opS(A,i,p)
rm = 0; ex = ''; [h,w,c] = size(A); Dn = distN(h,w);
switch i
    case 1
        g = toGray(A); F = fftshift(fft2(g)); Sp = log(1 + abs(F)); B = Sp/max(Sp(:));
        ex = 'Centre = basses frequences.';
    case {2,3,4,5,6,7,8}
        switch i
            case 2, Hm = double(Dn <= p);
            case 3, Hm = 1./(1 + (Dn/p).^4);
            case 4, Hm = exp(-(Dn.^2)/(2*p^2));
            case 5, Hm = double(Dn > p);
            case 6, Hm = 1 - 1./(1 + (Dn/p).^4);
            case 7, Hm = 1 - exp(-(Dn.^2)/(2*p^2));
            case 8, Hm = exp(-((Dn - p).^2)/(2*0.06^2));
        end
        B = freqApply(A,Hm);
        if i >= 5, B = B + 0.5; ex = 'Affichage decale de +0.5.'; end
    case 9
        [Hm,np] = notchMask(toGray(A),p); B = freqApply(A,Hm); ex = sprintf('%d frequences supprimees.',np);
    case 10
        gl = 0.5; gh = 1.8; Hm = (gh-gl)*(1 - exp(-(Dn.^2)/(2*p^2))) + gl; B = zeros(h,w,c);
        for k = 1:c
            F = fftshift(fft2(log(1 + A(:,:,k)))); B(:,:,k) = exp(real(ifft2(ifftshift(F.*Hm)))) - 1;
        end
        lo = min(B(:)); hi = max(B(:)); B = (B - lo)/(hi - lo + eps);
    case 11
        B = zeros(h,w,c); rm = 2;
        for k = 1:c
            F = fft2(A(:,:,k)); s = sort(abs(F(:)),'descend'); th = s(max(1,round(numel(s)*p/100)));
            F(abs(F) < th) = 0; B(:,:,k) = real(ifft2(F));
        end
        ex = sprintf('Taux de compression ~ 1:%.0f.',100/p);
    case 12
        g = toGray(A); F = fftshift(fft2(g)); Sp = log(1 + abs(F)); z = Sp/max(Sp(:));
        B = idx2rgb(round(z*63) + 1,jet(64)); ex = 'Palette jet comme imagesc.';
end
end
function Dn = distN(h,w)
[U,V] = meshgrid(1:w,1:h); Dn = sqrt((U - (floor(w/2)+1)).^2 + (V - (floor(h/2)+1)).^2)/(min(h,w)/2);
end
function B = freqApply(A,Hm)
[h,w,c] = size(A); B = zeros(h,w,c);
for k = 1:c, F = fftshift(fft2(A(:,:,k))); B(:,:,k) = real(ifft2(ifftshift(F.*Hm))); end
end
function [Hm,np] = notchMask(g,k)
[h,w] = size(g); F = fftshift(fft2(g)); Lm = log(1 + abs(F));
loc = conv2(padRep(Lm,7),ones(15)/225,'valid'); d = Lm - loc; sd = std(d(:));
pk = d > k*sd; pk(distN(h,w) < 0.04) = false;
pk = conv2(double(pk),ones(3),'same') > 0; Hm = double(~pk); np = sum(pk(:));
end

% =====================================================================
%  MODULE 6 : MORPHOLOGIE
% =====================================================================
function SE = seMask(type,n)
switch type
    case 1, SE = true(n);
    case 2, SE = false(n); c = (n+1)/2; SE(c,:) = true; SE(:,c) = true;
    otherwise, r = (n-1)/2; [X,Y] = meshgrid(-r:r); SE = (X.^2 + Y.^2) <= r^2 + 0.5;
end
end
function [B,rm,ex] = opM(A,i,SE)
rm = 0; ex = '';
switch i
    case 1, B = morph(A,SE,0);
    case 2, B = morph(A,SE,1);
    case 3, B = morph(morph(A,SE,0),SE,1);
    case 4, B = morph(morph(A,SE,1),SE,0);
    case 5, B = nrm(morph(A,SE,1) - morph(A,SE,0));
    case 6, B = nrm(A - morph(morph(A,SE,0),SE,1));
    case 7, B = nrm(morph(morph(A,SE,1),SE,0) - A);
    case 8, B = nrm(A - morph(A,SE,0));
    case 9, B = morph(morph(morph(morph(A,SE,0),SE,1),SE,1),SE,0);
end
end
function B = nrm(B)
B = max(B,0); B = B/(max(B(:)) + eps);
end
function B = morph(A,SE,isMax)
B = zeros(size(A));
for k = 1:size(A,3), B(:,:,k) = morph2D(A(:,:,k),SE,isMax); end
end
function B = morph2D(A,SE,isMax)
[h,w] = size(A); n = size(SE,1); p = (n-1)/2; P = padRep(A,p); first = true; B = A;
for r = 1:n
    for c = 1:n
        if SE(r,c)
            Q = P(r:h+r-1,c:w+c-1);
            if first, B = Q; first = false;
            elseif isMax, B = max(B,Q);
            else B = min(B,Q); end
        end
    end
end
end

% =====================================================================
%  MODULE 7 : ANALYSE
% =====================================================================
function [B,rm,ex] = opA(A,i,p)
rm = 0; ex = ''; g = toGray(A);
switch i
    case {1,2,3}
        [B,pct] = anomalyOp(A,i,p); ex = sprintf('Surface suspecte (rouge) : %.2f %% de l image.',pct);
    case 4
        t = otsuThr(g); mask = g > t; if mean(mask(:)) > 0.5, mask = ~mask; end
        B = overlayMask(A,mask); ex = sprintf('Seuil Otsu = %.3f. Surface de l objet : %.2f %%.',t,100*mean(mask(:)));
    case 5
        m = filt2D(g,1,31); z = min(abs(g - m)/(std(g(:)) + eps)/3,1);
        B = idx2rgb(round(z*63) + 1,hot(64));
    case 6
        mu = applyFilter(A,1,31); B = mu + p*(A - mu);
end
end
function [B,pct] = anomalyOp(A,mode,k)
g = toGray(A); fgm = g > 0.05; if sum(fgm(:)) < 10, fgm = true(size(g)); end
if mode == 3
    m = filt2D(g,1,7); s = filt2D(sqrt(max(filt2D(g.^2,1,7) - m.^2,0)),2,5);
else
    s = filt2D(g,2,5);
end
mu = mean(s(fgm)); sd = std(s(fgm));
if mode == 2, mask = s < mu - k*sd; else mask = s > mu + k*sd; end
mask = mask & fgm;
e = conv2(double(mask),ones(3),'same') == 9; mask = conv2(double(e),ones(3),'same') > 0;
B = overlayMask(A,mask); pct = 100*sum(mask(:))/numel(mask);
end
function B = overlayMask(A,mask)
B = toRGB(A); tg = [1 0.15 0.10];
for k = 1:3, ch = B(:,:,k); ch(mask) = 0.4*ch(mask) + 0.6*tg(k); B(:,:,k) = ch; end
end

% =====================================================================
%  MODULE 8 : SEGMENTATION (chapitre 5)
% =====================================================================
function [B,rm,ex] = opG(A,i,p,p2,seed)
rm = 0; ex = ''; g = toGray(A); [h,w] = size(g);
switch i
    case 1, B = double(g > p);
    case 2, B = double(g < p);
    case 3, B = double(g > min(p,p2) & g < max(p,p2));
    case 4, B = zeros(h,w); B(g < p) = 50/255; B(g >= p) = 150/255;
    case 5, B = zeros(h,w) + 200/255; B(g < p) = 150/255; B(g >= p2) = 50/255;
    case 6, t = otsuThr(g); B = double(g > t); ex = sprintf('Seuil d Otsu = %.3f (%.0f / 255).',t,255*t);
    case 7, t = valleyThr(g); B = double(g > t); ex = sprintf('Vallee de l histogramme : seuil = %.3f (%.0f / 255).',t,255*t);
    case 8, t = isodataThr(g); B = double(g > t); ex = sprintf('Seuil iteratif = %.3f (%.0f / 255).',t,255*t);
    case 9
        [B,pct] = regionGrow(A,g,seed,p); ex = sprintf('Germe (%d,%d) : region = %.2f %% de l image.',seed(1),seed(2),pct);
    case 10
        [B,tmp,nl] = quadSplit(g,p,round(p2)); ex = sprintf('%d feuilles dans le quad-tree.',nl); %#ok<ASGLU>
    case 11
        [tmp,L,nl] = quadSplit(g,0,round(p2)); [B,nr] = mergeLeaves(g,L,nl,p); %#ok<ASGLU>
        ex = sprintf('%d blocs fusionnes en %d regions.',nl,nr);
    case 12
        [tmp,L,nl] = quadSplit(g,p,round(p2)); [B,nr] = mergeLeaves(g,L,nl,p); %#ok<ASGLU>
        ex = sprintf('Split : %d feuilles, Merge : %d regions.',nl,nr);
    case 13
        t = otsuThr(g); mask = g > t; if mean(mask(:)) > 0.5, mask = ~mask; end
        er = conv2(double(mask),ones(3),'same') == 9; cont = mask & ~er;
        B = toRGB(A); r = B(:,:,1); gg = B(:,:,2); bb = B(:,:,3);
        r(cont) = 1; gg(cont) = 0; bb(cont) = 0; B = cat(3,r,gg,bb);
        ex = sprintf('Regions : %.1f %% de l image ; contours = bordure des regions.',100*mean(mask(:)));
end
end

function t = valleyThr(g)
n = histc(round(min(max(g(:),0),1)*255),0:255); n = n(:); s = conv(n,ones(7,1)/7); s = s(4:end-3);
[tmp,p1] = max(s); d = ((1:256)' - p1).^2; [tmp,p2] = max(s.*d); %#ok<ASGLU>
a = min(p1,p2); b = max(p1,p2);
if b - a < 3, t = otsuThr(g); return; end
[tmp,m] = min(s(a:b)); t = (a + m - 2)/255;
end
function t = isodataThr(g)
t = mean(g(:));
for it = 1:100
    lo = g(g <= t); hi = g(g > t);
    if isempty(lo) || isempty(hi), break; end
    tn = (mean(lo) + mean(hi))/2;
    if abs(tn - t) < 1e-4, t = tn; break; end
    t = tn;
end
end
function [B,pct] = regionGrow(A,g,seed,tol)
[h,w] = size(g); r = seed(1); c = seed(2);
ref = mean(mean(g(max(1,r-2):min(h,r+2),max(1,c-2):min(w,c+2))));
cand = abs(g - ref) <= tol; cand(r,c) = true;
R = false(h,w); R(r,c) = true;
for it = 1:3000
    Rn = (conv2(double(R),ones(3),'same') > 0) & cand;
    if nnz(Rn) == nnz(R), break; end
    R = Rn;
end
pct = 100*nnz(R)/numel(R); B = overlayMask(A,R);
end
function [B,L,nl] = quadSplit(g,thr,minsz)
% division recursive en 4 blocs (quad-tree) tant que le bloc n est pas homogene
[h,w] = size(g); B = zeros(h,w); L = zeros(h,w); q = [1 h 1 w]; nl = 0;
while ~isempty(q)
    r1 = q(end,1); r2 = q(end,2); c1 = q(end,3); c2 = q(end,4); q(end,:) = [];
    blk = g(r1:r2,c1:c2); bh = r2 - r1 + 1; bw = c2 - c1 + 1;
    if std(blk(:)) <= thr || (bh <= minsz && bw <= minsz) || bh < 2 || bw < 2
        nl = nl + 1; B(r1:r2,c1:c2) = mean(blk(:)); L(r1:r2,c1:c2) = nl;
    else
        rmid = floor((r1 + r2)/2); cmid = floor((c1 + c2)/2);
        q = [q; r1 rmid c1 cmid; r1 rmid cmid+1 c2; rmid+1 r2 c1 cmid; rmid+1 r2 cmid+1 c2]; %#ok<AGROW>
    end
end
end
function [B,nr] = mergeLeaves(g,L,nl,tol)
% fusion des feuilles voisines dont les moyennes different de moins que tol
cnt = accumarray(L(:),1,[nl 1]); sums = accumarray(L(:),g(:),[nl 1]);
pa = [reshape(L(:,1:end-1),[],1); reshape(L(1:end-1,:),[],1)];
pb = [reshape(L(:,2:end),[],1); reshape(L(2:end,:),[],1)];
kp = pa ~= pb; pairs = unique([min(pa(kp),pb(kp)) max(pa(kp),pb(kp))],'rows');
par = 1:nl; sumR = sums; cntR = cnt;
for q = 1:size(pairs,1)
    ra = ufRoot(par,pairs(q,1)); rb = ufRoot(par,pairs(q,2));
    if ra ~= rb && abs(sumR(ra)/cntR(ra) - sumR(rb)/cntR(rb)) <= tol
        par(rb) = ra; sumR(ra) = sumR(ra) + sumR(rb); cntR(ra) = cntR(ra) + cntR(rb);
    end
end
rt = zeros(1,nl);
for k = 1:nl, rt(k) = ufRoot(par,k); end
mr = sumR(rt)./cntR(rt); mr = mr(:)'; B = reshape(mr(L),size(L)); nr = numel(unique(rt));
end

% =====================================================================
%  MODULE 9 : OPERATIONS ENTRE DEUX IMAGES
% =====================================================================
function [B,rm,ex] = opI(A,i,p,B2)
rm = 0; ex = ''; c = size(A,3);
if i == 11
    B = double(toGray(A) <= 0.5); ex = 'Image binarisee a 0.5 puis inversee.'; return;
end
B2 = matchSize(B2,size(A,1),size(A,2),c);
switch i
    case 1, B = A + B2;
    case 2, B = A - B2;
    case 3, B = B2 - A;
    case 4, B = abs(A - B2);
    case 5, B = p*A + (1-p)*B2;
    case 6, B = A.*B2;
    case 7, B = max(A,B2);
    case 8, B = min(A,B2);
    case 9, B = double(toGray(A) > 0.5 | toGray(B2) > 0.5);
    case 10, B = double(toGray(A) > 0.5 & toGray(B2) > 0.5);
    case 12, B = double(xor(toGray(A) > 0.5,toGray(B2) > 0.5));
    case 13, B = A + repmat(double(toGray(B2) > 0.5),[1 1 c]);
end
end
function B = matchSize(B2,h,w,c)
[h2,w2,c2] = size(B2);
if h2 ~= h || w2 ~= w
    [X,Y] = meshgrid(linspace(1,w2,w),linspace(1,h2,h)); T = zeros(h,w,c2);
    for k = 1:c2, T(:,:,k) = interp2(B2(:,:,k),X,Y,'linear'); end
    B2 = T;
end
if c == 3 && size(B2,3) == 1
    B2 = repmat(B2,[1 1 3]);
elseif c == 1 && size(B2,3) == 3
    B2 = toGray(B2);
end
B = B2;
end

% =====================================================================
%  OUTILS COMMUNS
% =====================================================================
function G = toGray(A)
if isempty(A), G = []; return; end
if size(A,3) == 3, G = 0.2989*A(:,:,1) + 0.5870*A(:,:,2) + 0.1140*A(:,:,3); else G = A(:,:,1); end
end
function B = toRGB(A)
if size(A,3) == 1, A = repmat(A,[1 1 3]); end
B = min(max(A,0),1);
end
function m = metrics(ref,img)
m = [];
if isempty(ref) || isempty(img), return; end
a = toGray(ref); b = toGray(img);
if ~isequal(size(a),size(b)), return; end
d = a(:) - b(:); mse = mean(d.^2); ps = calculPSNR(a,b);
a0 = a(:) - mean(a(:)); b0 = b(:) - mean(b(:));
r = sum(a0.*b0)/(sqrt(sum(a0.^2)*sum(b0.^2)) + eps);
m = [ps mse r];
end
function ps = calculPSNR(A,B)
% equivalent vectorise de calculPSNR.m (images dans [0,1] ramenees sur 0..255)
Z = (double(A) - double(B))*255; Erreur = mean(Z(:).^2);
ps = min(10*log10((255*255)/max(Erreur,1e-10)),100);
end

% =====================================================================
%  ASSISTANT : MODE SIMPLE / EXPERT, DIAGNOSTIC, SOLUTIONS GUIDEES
% =====================================================================
function i = opIdx(H,k)
% indice reel de l operation choisie (le mode Simple n affiche qu une selection)
v = get(H.pop{k},'Value'); i = v;
if isfield(H,'vis') && numel(H.vis) >= k && ~isempty(H.vis{k})
    i = H.vis{k}(min(v,numel(H.vis{k})));
end
end

function [idx,nm] = simpleSet(k)
% operations proposees en mode Simple : indices reels + noms en langage clair
idx = []; nm = {};
switch k
    case 1
        idx = [1 2 3 4 6 8 9 10 11 24 12 7 14];
        nm = {'Tourner a droite (90 deg)','Tourner a gauche (90 deg)','Tourner d un angle libre','Miroir gauche-droite', ...
              'Reduire / agrandir','Passer en noir et blanc (niveaux de gris)','Plus clair / plus sombre (luminosite)', ...
              'Plus / moins de contraste','Eclaircir les zones sombres (gamma)','Contraste automatique (imadjust)', ...
              'Etaler le contraste (egalisation)','Negatif','Noir et blanc pur (Otsu)'};
    case 2
        idx = [1 2 5 8];
        nm = {'Grain (bruit gaussien)','Points noirs et blancs (poivre et sel)','Taches (speckle)','Rayures (bruit periodique)'};
    case 3
        idx = [1 2 3 4 12 13 14];
        nm = {'Flouter doucement (Moyenne)','Lisser naturellement (Gaussien)','Supprimer les points isoles (Median)', ...
              'Reduire le grain (Wiener)','Lisser sans flouter les contours (Bilateral)','Rendre plus net (Rehaussement)', ...
              'Rendre plus net (Masque flou)'};
    case 4
        idx = [1 6 8 9 7 17];
        nm = {'Trouver les contours (Sobel)','Contours fins et propres (Canny)','Compter les objets', ...
              'Regrouper par niveaux de gris (K-moyennes)','Trouver les coins (Harris)','Reperer les zones texturees'};
    case 5
        idx = [1 4 7 9 10 11];
        nm = {'Voir le spectre de frequences','Flouter (passe-bas gaussien)','Faire ressortir les contours (passe-haut gaussien)', ...
              'Enlever les rayures (notch automatique)','Corriger l eclairage (homomorphique)','Compresser l image (Fourier)'};
    case 6
        idx = [1 2 3 4 9];
        nm = {'Retrecir les objets clairs (erosion)','Agrandir les objets clairs (dilatation)', ...
              'Supprimer les petits objets clairs (ouverture)','Boucher les petits trous (fermeture)', ...
              'Nettoyer une image noir et blanc (lissage)'};
    case 7
        idx = [1 2 4 5];
        nm = {'Reperer les zones anormalement claires','Reperer les zones anormalement sombres', ...
              'Mesurer la surface de l objet','Carte de chaleur : ou ca s ecarte ?'};
    case 8
        idx = [6 1 9 13 10];
        nm = {'Separer objet et fond (automatique, Otsu)','Choisir le seuil moi-meme','Cliquer sur une zone (croissance de regions)', ...
              'Contours des regions','Diviser en blocs homogenes (quad-tree)'};
    case 9
        idx = [1 2 4 5 13];
        nm = {'Additionner les deux images','Soustraire (img1 - img2)','Voir les differences', ...
              'Fondu entre les deux images','Superposer des contours'};
end
end

function H = applyMode(H,simple)
% remplit les menus d operations selon le mode (Simple = selection claire, Expert = tout)
H.simple = simple; nmod = numel(H.pop); H.vis = cell(1,nmod); prof = 0;
if isfield(H,'profile'), prof = H.profile; end
for k = 1:nmod
    M = modDef(k); set(H.pop{k},'Value',1);
    if simple
        [idx,nm] = simpleSet(k); po = profOps(prof,k);
        if ~isempty(po)
            nm2 = cell(1,numel(po));
            for q = 1:numel(po)
                j = find(idx == po(q),1);
                if isempty(j), nm2{q} = M.ops{po(q),1}; else nm2{q} = nm{j}; end
            end
            idx = po; nm = nm2;
        end
        H.vis{k} = idx; set(H.pop{k},'String',nm);
    else
        set(H.pop{k},'String',M.ops(:,1));
    end
end
if simple
    set(H.bMode,'String','Mode : Simple');
else
    set(H.bMode,'String','Mode : Expert');
end
end

function cbMode(src,~)
H = guidata(src); H = applyMode(H,~H.simple);
for k = 1:numel(H.pop), setupParam(H,k); end
if opIdx(H,3) == 13, set(H.popSz3,'Enable','off'); else set(H.popSz3,'Enable','on'); end
updateInfo(H); guidata(H.fig,H);
if H.simple
    setStat(H,'Mode Simple : une selection d operations avec des noms clairs. Passez en Expert pour tout voir.');
else
    setStat(H,'Mode Expert : toutes les operations, avec leurs noms.');
end
end

% ---------- fenetre Assistant ----------
function ok = guideAlive(H)
ok = isfield(H,'wiz') && ~isempty(H.wiz) && ishandle(H.wiz) && strcmp(get(H.wiz,'Tag'),'ImageLabGuide');
end

function guideGoal(f,g)
% remplit la liste de solutions pour l objectif g (0 = aucun) ; les solutions conseillees passent en tete
W = guidata(f); R = recipes(); ids = [];
if g > 0
    for r = 1:size(R,1)
        if R{r,1} == g, ids(end+1) = r; end %#ok<AGROW>
    end
    isr = ismember(ids,W.D.rec); ids = [ids(isr) ids(~isr)];
end
W.goal = g; W.ids = ids; list = cell(1,numel(ids));
for q = 1:numel(ids)
    if ismember(ids(q),W.D.rec)
        list{q} = ['* ' R{ids(q),2}];
    else
        list{q} = ['   ' R{ids(q),2}];
    end
end
if isempty(list), list = {' '}; end
set(W.lst,'Value',1); set(W.lst,'String',list);
guidata(f,W); guideShowDesc(f);
end

function guideShowDesc(f)
W = guidata(f); R = recipes();
if isempty(W.ids)
    if W.goal == 0
        s = 'Choisissez un objectif ci-dessus, ou lancez l amelioration automatique.';
    else
        s = 'Aucune solution pour cet objectif.';
    end
else
    r = W.ids(min(max(get(W.lst,'Value'),1),numel(W.ids)));
    s = [R{r,3} '  Etapes : ' stepsText(R{r,4}) '.'];
end
set(W.desc,'String',s);
end

function cbGuideGoal(src,~,g)
guideGoal(get(src,'Parent'),g);
end
function cbGuideSel(src,~)
guideShowDesc(get(src,'Parent'));
end
function cbGuideClose(src,~)
f = get(src,'Parent'); W = guidata(f); set(f,'Visible','off');
if ishandle(W.main), figure(W.main); end
end

function cbGuideRun(src,~)
f = get(src,'Parent'); W = guidata(f);
if isempty(W.ids)
    set(W.desc,'String','Choisissez d abord un objectif, puis une solution dans la liste.'); return;
end
r = W.ids(min(max(get(W.lst,'Value'),1),numel(W.ids)));
if doRecipe(W.main,r), set(f,'Visible','off'); figure(W.main); end
end

function cbGuideAuto(src,~)
f = get(src,'Parent'); W = guidata(f); R = recipes(); r = 0;
for q = 1:numel(W.D.rec)
    if R{W.D.rec(q),1} == 1, r = W.D.rec(q); break; end
end
if r == 0
    set(W.desc,'String','Rien de precis a corriger automatiquement : choisissez un objectif ci-dessous.'); return;
end
if doRecipe(W.main,r), set(f,'Visible','off'); figure(W.main); end
end

% ---------- execution d une solution (suite d operations) ----------
function ok = doRecipe(mainFig,r)
H = guidata(mainFig); ok = false; if ~needImage(H), return; end
R = recipes(); S = H.S.work; B = S.img; st = R{r,4};
set(H.popSrc,'Value',1); set(H.fig,'Pointer','watch'); drawnow;
try
    for q = 1:size(st,1)
        B = applyStep(B,st(q,:));
        if isempty(B), error('cette etape ne s applique pas a cette image'); end
    end
catch err
    set(H.fig,'Pointer','arrow'); setStat(H,['Erreur dans la solution : ' err.message]); return;
end
set(H.fig,'Pointer','arrow');
rm = 0; if R{r,1} == 1, rm = 1; end
runOp(H,B,rm,S,'Image de travail',R{r,2},['Etapes : ' stepsText(st) '.']);
ok = true;
end

function B = applyStep(A,st)
% st = [module operation p p2 taille]
k = st(1); i = st(2); p = st(3); p2 = st(4); n = st(5);
switch k
    case 1, B = opT(A,i,p,p2);
    case 3, B = opF(A,i,n,p);
    case 4, B = opX(A,i,p,p2);
    case 5, B = opS(A,i,p);
    case 6, B = opM(A,i,seMask(1,n));
    case 7, B = opA(A,i,p);
    case 8, B = opG(A,i,p,p2,[]);
    otherwise, B = [];
end
if ~isempty(B), B = min(max(B,0),1); end
end

function s = stepName(st)
M = modDef(st(1)); s = M.ops{st(2),1};
if st(1) == 3, s = sprintf('%s %dx%d',s,st(5),st(5)); end
end
function s = stepsText(st)
s = '';
for q = 1:size(st,1)
    if q > 1, s = [s ' > ']; end %#ok<AGROW>
    s = [s stepName(st(q,:))]; %#ok<AGROW>
end
end

function R = recipes()
% {objectif, nom, explication, etapes [module operation p p2 taille], drapeaux du diagnostic}
R = {
1,'Nettoyer les points noirs et blancs','Bruit poivre et sel : le filtre median remplace chaque pixel par la valeur mediane de son voisinage. Les points aberrants disparaissent, les contours restent nets.',[3 3 0 0 3],{'sp'};
1,'Reduire le grain (bruit gaussien)','Le filtre de Wiener adaptatif lisse les zones homogenes et protege les zones tres contrastees.',[3 4 0 0 5],{'gn'};
1,'Eclaircir une image sombre','Correction gamma 0.6 : revele les details des zones sombres. Puis contraste automatique.',[1 11 0.6 0 0; 1 24 0 0 0],{'dark'};
1,'Renforcer le contraste (doux)','Etirement automatique de la dynamique (imadjust). Garde un aspect naturel.',[1 24 0 0 0],{'lowc'};
1,'Renforcer le contraste (fort)','Egalisation d histogramme : etale les niveaux de gris. Contraste maximal, peut paraitre artificiel.',[1 12 0 0 0],{'none'};
1,'Rendre plus nette','Reduit un peu le bruit, puis ajoute les details (masque flou). Evite d amplifier le grain.',[3 4 0 0 3; 3 14 0 0 3],{'blur'};
1,'Enlever les rayures (bruit periodique)','Detecte les pics du spectre de Fourier, les supprime, puis reconstruit l image.',[5 9 5 0 0],{'per'};
1,'Corriger un eclairage inegal','Filtrage homomorphique : attenue les variations lentes de lumiere et garde les details.',[5 10 0.1 0 0],{'light'};
2,'Contours propres (Canny)','Lissage, gradient, suppression des non-maxima et hysteresis : contours fins d un pixel.',[4 6 0.2 0 0],{'none'};
2,'Contours sur une image bruitee','On nettoie d abord avec un median, sinon le bruit cree de faux contours. Puis detecteur de Canny.',[3 3 0 0 3; 4 6 0.2 0 0],{'noisy'};
2,'Compter les objets','Binarisation d Otsu puis etiquetage des composantes connexes. Le nombre d objets est affiche dans la barre d etat.',[4 8 40 0 0],{'none'};
2,'Trouver les coins (Harris)','Points d interet : endroits ou le gradient change dans deux directions.',[4 7 0.1 0 0],{'none'};
3,'Separation automatique objet / fond','Seuil d Otsu : il choisit tout seul la valeur qui separe le mieux les deux populations de gris.',[8 6 0 0 0],{'sep'};
3,'Separation propre (lisser, seuiller, nettoyer)','Lissage gaussien pour calmer le bruit, seuil d Otsu, puis lissage morphologique pour enlever les petits defauts.',[3 2 0 0 5; 8 6 0 0 0; 6 9 0 0 3],{'noisy'};
3,'Regions homogenes (Split and Merge)','Division en blocs puis fusion des blocs voisins qui se ressemblent.',[8 12 0.06 4 0],{'none'};
3,'Contours des regions','Regions par Otsu, puis bordure de chaque region tracee en rouge.',[8 13 0 0 0],{'none'};
4,'Reperer les zones anormalement claires','Pixels plus clairs que la moyenne + 2 ecarts-types, colores en rouge. Ex : calcifications.',[7 1 2 0 0],{'none'};
4,'Reperer les zones anormalement sombres','Pixels plus sombres que la moyenne - 2 ecarts-types, colores en rouge. Ex : lesions sombres.',[7 2 2 0 0],{'none'};
4,'Mesurer la surface de l objet','Isole l objet avec Otsu et donne le pourcentage de surface qu il occupe.',[7 4 0 0 0],{'sep'};
4,'Carte de chaleur : ou ca s ecarte ?','Rouge et jaune = zones qui s ecartent de leur voisinage.',[7 5 0 0 0],{'none'}};
end

% ---------- l Image Doctor : diagnostic automatique ----------
function D = diagnose(A)
g = toGray(A); L = {};
F = struct('sp',false,'gn',false,'blur',false,'lowc',false,'dark',false,'bright',false, ...
           'per',false,'light',false,'sep',false,'noisy',false);
if size(A,3) == 1, kind = 'niveaux de gris'; else kind = 'couleur'; end
L{end+1} = sprintf('Image %d x %d, %s.',size(g,2),size(g,1),kind);
mu = mean(g(:)); s = sort(g(:)); N = numel(s);
p1 = s(max(1,round(0.01*N))); p99 = s(min(N,round(0.99*N)));
if mu < 0.30
    F.dark = true; L{end+1} = sprintf('- Image sombre (luminosite moyenne %.2f).',mu);
elseif mu > 0.75
    F.bright = true; L{end+1} = sprintf('- Image tres claire (luminosite moyenne %.2f).',mu);
end
if p99 - p1 < 0.45
    F.lowc = true; L{end+1} = sprintf('- Contraste faible : les niveaux n utilisent que %.0f %% de la plage.',100*(p99 - p1));
end
% poivre et sel : pixels tres differents de la mediane de leur voisinage
m = filt2D(g,3,3); f1 = mean(abs(g(:) - m(:)) > 0.35);
if f1 > 0.01
    F.sp = true; L{end+1} = sprintf('- Points isoles tres noirs ou tres blancs (%.1f %% des pixels) : bruit poivre et sel probable.',100*f1);
end
% bruit gaussien : estimation de Immerkaer (reponse a un masque Laplacien)
R = conv2(g,[1 -2 1; -2 4 -2; 1 -2 1],'valid'); sg = sqrt(pi/2)*sum(abs(R(:)))/(6*numel(R));
if ~F.sp && sg > 0.035
    F.gn = true; L{end+1} = sprintf('- Grain visible (bruit estime : %.3f) : bruit de type gaussien probable.',sg);
end
% flou : peu de variance du Laplacien
lv = var(reshape(conv2(g,[0 1 0; 1 -4 1; 0 1 0],'valid'),[],1));
if ~F.sp && ~F.gn && lv < 0.0006
    F.blur = true; L{end+1} = '- Image un peu floue : peu de details fins.';
end
% motif periodique : pics isoles dans le spectre
[Hm,np] = notchMask(g,6); %#ok<ASGLU>
if np >= 36
    F.per = true; L{end+1} = sprintf('- Motif periodique (%d frequences isolees dans le spectre) : rayures possibles.',np);
end
% eclairage inegal
lf = filt2D(g,1,31);
if std(lf(:)) > 0.15
    F.light = true; L{end+1} = '- Eclairage inegal : de grandes zones plus claires et plus sombres.';
end
% objet bien separe du fond ? (variance inter-classes d Otsu / variance totale)
t = otsuThr(g); lo = g(g <= t); hi = g(g > t);
if ~isempty(lo) && ~isempty(hi)
    w1 = numel(lo)/numel(g); eta = w1*(1 - w1)*(mean(lo) - mean(hi))^2/(var(g(:)) + eps);
    if eta > 0.65
        F.sep = true; L{end+1} = '- Objet bien distinct du fond : la separation automatique devrait bien marcher.';
    end
end
F.noisy = F.sp || F.gn;
if numel(L) == 1, L{end+1} = '- Aucun defaut majeur detecte. Choisissez un objectif ci-dessous.'; end
Rc = recipes(); rec = [];
for r = 1:size(Rc,1)
    tg = Rc{r,5};
    for q = 1:numel(tg)
        if isfield(F,tg{q}) && F.(tg{q}), rec(end+1) = r; break; end %#ok<AGROW>
    end
end
D.lines = L(:); D.rec = rec; D.F = F;
end

% =====================================================================
%  PROFILS D USAGE : chaque profil n affiche que les modules utiles
% =====================================================================
function [nm,sh,ds] = profInfo(p)
N = {'Retoucher une photo','Analyse medicale ou scientifique','Detecter et compter des objets'};
S = {'Photo','Medical','Objets'};
D = {'Corriger, eclaircir, nettoyer, rendre plus net. Pour un usage simple.', ...
     'Radios, retine, echographies : contraste, reduction du bruit, zones suspectes, segmentation. Outil pedagogique, pas un diagnostic medical.', ...
     'Contours, formes, objets : nettoyer l image, separer objet et fond, compter et mesurer.'};
nm = N{p}; sh = S{p}; ds = D{p};
end

function v = profMods(p)
% modules visibles (dans l ordre d un parcours typique) pour chaque profil
switch p
    case 1, v = [1 3 5 9];
    case 2, v = [1 2 3 7 8 4];
    case 3, v = [1 2 3 4 8 6];
    otherwise, v = 1:9;
end
end

function idx = profOps(p,k)
% operations proposees (mode Simple) propres a un profil ; vide = selection par defaut du module
idx = [];
switch p
    case 1
        if k == 1, idx = [1 2 3 4 6 8 9 10 11 24 12 7]; end
        if k == 5, idx = [4 7 9 10]; end
    case 2
        switch k
            case 1, idx = [8 7 9 10 11 12 13 24 25 27];
            case 4, idx = [1 6 8 9 17 18];
            case 7, idx = [1 2 3 4 5 6];
            case 8, idx = [6 7 8 1 9 13 10 12];
        end
    case 3
        switch k
            case 1, idx = [8 9 10 12 24 14 6 1 2];
            case 8, idx = [6 1 9 13 10 12];
        end
end
end

function H = layoutSide(H)
% barre laterale : seuls les modules du profil sont affiches, sans trous
vis = profMods(H.profile);
for k = 1:numel(H.side)
    j = find(vis == k,1);
    if isempty(j)
        set(H.side(k),'Visible','off');
    else
        set(H.side(k),'Visible','on','Position',[0.008 0.780-(j-1)*0.066 0.075 0.058]);
    end
end
end

function H = setProfile(H,p)
H.profile = p; H = applyMode(H,true);
H = layoutSide(H);
[nm,sh] = profInfo(p); %#ok<ASGLU>
set(H.txtProf,'String',['Usage : ' sh]);
for k = 1:numel(H.pop), setupParam(H,k); end
if opIdx(H,3) == 13, set(H.popSz3,'Enable','off'); else set(H.popSz3,'Enable','on'); end
vis = profMods(p); t = H.tab; if ~any(vis == t), t = vis(1); end
H = switchTab(H,t);
end

% =====================================================================
%  DESCRIPTIONS EN MOTS SIMPLES (mode Simple) - une par operation, meme ordre que modDef
% =====================================================================
function s = simpleDesc(k,i)
d = {};
switch k
case 1
d = { ...
'Tourne l image d un quart de tour vers la droite, comme une photo que l on tourne sur une table. Rien n est perdu.', ...
'Tourne l image d un quart de tour vers la gauche. Rien n est perdu.', ...
'Tourne l image de l angle que vous voulez. Le curseur choisit de combien. Les coins qui apparaissent sont noirs.', ...
'Retourne l image comme dans un miroir : la gauche devient la droite.', ...
'Retourne l image de haut en bas, comme un reflet dans l eau.', ...
'Rend l image plus petite ou plus grande (le curseur regle la taille). Agrandie, elle devient un peu floue car aucun detail n est ajoute.', ...
'Inverse les tons : le clair devient sombre et le sombre devient clair, comme sur un negatif de pellicule. Pratique pour mieux voir les details clairs d une radio.', ...
'Enleve les couleurs et ne garde que des nuances de gris, comme une photo en noir et blanc.', ...
'Rend toute l image plus claire ou plus sombre. Curseur vers la droite : plus clair. Vers la gauche : plus sombre.', ...
'Accentue la difference entre les zones claires et sombres. Plus le curseur monte, plus c est marque. Trop haut, l image devient dure.', ...
'Eclaircit ou assombrit surtout les tons moyens, sans bruler les blancs. Une valeur sous 1 fait apparaitre les details caches dans les ombres.', ...
'Repartit les tons de facon equilibree : une image terne ou trop sombre retrouve du relief. Le resultat peut paraitre un peu artificiel.', ...
'Etire les tons pour que l image utilise toute la gamme du noir au blanc. Plus doux que l option precedente : l image garde un aspect naturel.', ...
'Transforme l image en noir et blanc pur : chaque point devient noir ou blanc. L application choisit toute seule la limite. Utile pour separer un objet du fond.', ...
'Comme l option precedente, mais c est vous qui placez avec le curseur la limite entre le noir et le blanc.', ...
'Reduit le nombre de nuances utilisees : l image prend un aspect de dessin a peu de couleurs. Le curseur donne le nombre de nuances.', ...
'Garde seulement le centre de l image, comme un zoom. Le curseur regle la part conservee.', ...
'Penche l image sur le cote, comme une pile de feuilles que l on pousse.', ...
'Echange les lignes et les colonnes : l image est retournee en diagonale.', ...
'Eclaircit ou assombrit l image en multipliant ses tons. Sous 1 elle s assombrit, au-dessus de 1 elle s eclaircit.', ...
'Eclaircit les zones sombres sans trop toucher aux zones claires. Bien pour voir des details dans l ombre.', ...
'Montre l image decomposee en teinte, intensite de la couleur et luminosite. Les couleurs bizarres sont normales : ce n est pas une erreur.', ...
'Montre l image decomposee en luminosite et en information de couleur. Les couleurs bizarres sont normales.', ...
'Ameliore le contraste automatiquement en ignorant les points les plus extremes. Un bon premier essai sur une image terne.', ...
'Indique quels tons doivent devenir noir pur. Tout ce qui est plus sombre que le curseur devient noir. Sert a gagner du contraste a la main.', ...
'Reduit l ecart entre le noir et le blanc : l image devient plus claire et plus douce, comme voilee.', ...
'Remplace les points tout noirs ou tout blancs par un gris moyen. Pratique sur une radio ou une retine pour ignorer le fond noir qui fausse les reglages.'};
case 2
d = { ...
'Ajoute un grain fin sur toute l image, comme sur une photo prise de nuit. Le curseur regle la force du grain.', ...
'Parseme l image de petits points noirs et blancs, comme du poivre et du sel. Le curseur regle le nombre de points.', ...
'Ajoute seulement des points blancs. Le curseur regle leur nombre.', ...
'Ajoute seulement des points noirs. Le curseur regle leur nombre.', ...
'Ajoute un grain granuleux, plus visible dans les zones claires, comme sur une echographie.', ...
'Ajoute un grain qui depend de la lumiere, comme sur une photo prise avec tres peu de lumiere.', ...
'Ajoute un leger grain regulier sur toute l image.', ...
'Ajoute des rayures regulieres, comme des lignes de parasites sur un vieux televiseur.'};
case 3
d = { ...
'Floute doucement l image en melangeant chaque point avec ses voisins. Cache un peu le grain mais adoucit aussi les contours. Sans effet sur les points noirs et blancs.', ...
'Lisse l image de facon naturelle : les voisins proches comptent plus que les lointains. Bon contre le grain fin. Le curseur regle la force du lissage.', ...
'Supprime les points noirs et blancs isoles sans abimer les contours. Le meilleur choix contre le poivre et sel.', ...
'Reduit le grain en lissant les zones unies et en protegeant les zones detaillees. Bon contre le grain fin et les echographies.', ...
'Fait grossir les zones sombres. Supprime les points blancs mais assombrit l image.', ...
'Fait grossir les zones claires. Supprime les points noirs mais eclaircit l image.', ...
'Fait la moyenne entre le point le plus clair et le plus sombre autour de chaque point. Utile contre un grain regulier.', ...
'Ignore les points les plus extremes autour de chaque point, puis fait la moyenne. Bon compromis quand il y a plusieurs sortes de bruit a la fois.', ...
'Lisse l image en gardant un peu plus de details que le filtre Moyenne. Bon contre le grain fin.', ...
'Elimine les points noirs. Attention : il renforce les points blancs.', ...
'Elimine les points blancs. Attention : il renforce les points noirs.', ...
'Lisse l image sans flouter les contours : il ne melange que les points qui se ressemblent. Resultat tres propre, mais plus lent.', ...
'Rend l image plus nette en accentuant les details. Attention : il renforce aussi le grain.', ...
'Rend l image plus nette, comme dans les logiciels de photo. Attention : il renforce aussi le grain.', ...
'Reglage avance : le curseur choisit un comportement entre le filtre Minimum, le filtre Median et le filtre Maximum.'};
case 4
d = { ...
'Trouve les contours, c est-a-dire les endroits ou l image passe vite du clair au sombre. Le resultat ressemble a un dessin au trait. Le curseur regle la sensibilite.', ...
'Trouve les contours comme Sobel, avec un peu plus de sensibilite au grain.', ...
'Trouve des contours tres fins et tres vite, mais le grain le trompe facilement.', ...
'Trouve les contours dans toutes les directions. Tres sensible au grain : nettoyez l image avant.', ...
'Trouve des contours propres et fermes en lissant d abord l image. Le curseur regle la sensibilite.', ...
'Le meilleur detecteur de contours : traits fins, propres et continus. Le curseur regle la severite : plus haut, moins de contours.', ...
'Trouve les coins des objets, marques en rouge. Le curseur regle la sensibilite.', ...
'Compte les objets de l image et colore chacun differemment. Le nombre d objets s affiche en bas. Le curseur ignore les objets trop petits.', ...
'Regroupe les points de l image en quelques groupes de tons semblables et colore chaque groupe. Le curseur choisit le nombre de groupes.', ...
'Montre uniquement la part de rouge de l image.', ...
'Montre uniquement la part de vert de l image.', ...
'Montre uniquement la part de bleu de l image.', ...
'Montre la couleur pure de chaque point, sans tenir compte de la lumiere. Utile pour separer des objets par leur couleur.', ...
'Montre a quel point chaque couleur est vive : le gris est sombre, les couleurs vives sont claires.', ...
'Montre la luminosite de chaque point.', ...
'Montre une couche d information de l image. Les premieres couches montrent les grandes formes, les dernieres ressemblent a du grain. Le curseur choisit la couche.', ...
'Montre ou l image est lisse (sombre) et ou elle est rugueuse ou detaillee (clair).', ...
'Transforme l image en carte de sa texture : chaque point est decrit par la facon dont il se compare a ses voisins.', ...
'Montre les contours verticaux, c est-a-dire les changements de gauche a droite.', ...
'Montre les contours horizontaux, c est-a-dire les changements de haut en bas.', ...
'Trouve les contours puis ne garde que les plus forts. Le curseur fixe la force minimale : plus haut, moins de traits.', ...
'Cherche les contours dans 8 directions et garde la meilleure reponse. Trouve des contours dans tous les sens. Le curseur regle la sensibilite.', ...
'Trouve les contours avec trois variantes au choix (le curseur choisit). Tres sensible au grain.', ...
'Trouve des contours tres fins, d un seul point d epaisseur. Le curseur regle la severite.', ...
'Garde les traits forts et ceux qui y sont relies, et ignore le grain isole. Le premier curseur fixe le seuil des traits faibles, le second celui des traits surs.', ...
'Comme l option precedente, puis rejoint les traits interrompus pour fermer les formes.', ...
'Dessine les contours en blanc par-dessus l image de depart, pour les voir en contexte. Le curseur regle la sensibilite.', ...
'Trouve les contours avec la methode de votre choix : 1 Sobel, 2 Prewitt, 3 Roberts. Le seuil est choisi automatiquement.'};
case 5
d = { ...
'Montre l image comme une carte de ses rythmes : le centre represente les grandes formes douces, les bords les petits details et le grain. Des points isoles revelent un motif repete, comme des rayures.', ...
'Floute l image en retirant les petits details. Le curseur regle ce qui est garde. Peut creer de legers halos autour des contours.', ...
'Floute l image en douceur, avec peu de halos. Le curseur regle ce qui est garde.', ...
'Floute l image tres proprement, sans aucun halo. Le curseur regle ce qui est garde.', ...
'Ne garde que les petits details et les contours (affiches sur fond gris). Le curseur regle la taille des details gardes.', ...
'Ne garde que les petits details et les contours, avec une coupure douce (fond gris).', ...
'Ne garde que les petits details et les contours, sans halo (fond gris).', ...
'Garde une seule taille de details, ni trop gros ni trop fins (fond gris). Le curseur choisit la taille.', ...
'Efface automatiquement les rayures regulieres d une image. Le curseur regle la prudence : plus il est bas, plus de rayures sont retirees.', ...
'Corrige un eclairage inegal : attenue les zones trop claires ou trop sombres tout en gardant les details.', ...
'Compresse l image en ne gardant qu une petite partie de l information. Le curseur donne la part gardee : moins vous gardez, plus l image perd en qualite.', ...
'Montre la carte des rythmes de l image en couleurs.'};
case 6
d = { ...
'Fait retrecir les formes claires et supprime les petits points clairs. Sert a nettoyer.', ...
'Fait grossir les formes claires et bouche les petits trous.', ...
'Supprime les petits objets clairs sans changer la taille des gros.', ...
'Bouche les petits trous sombres et relie les objets proches.', ...
'Dessine le contour des formes.', ...
'Fait ressortir les petits details clairs, comme les taches ou les reflets.', ...
'Fait ressortir les petits details sombres, comme les fissures ou les pores.', ...
'Dessine un fin contour a l interieur des formes.', ...
'Nettoie une image en noir et blanc : retire les petits points et bouche les petits trous. Astuce : passez d abord l image en noir et blanc pur.'};
case 7
d = { ...
'Colore en rouge les zones anormalement claires. Le curseur regle la severite : plus haut, moins de zones.', ...
'Colore en rouge les zones anormalement sombres. Le curseur regle la severite : plus haut, moins de zones.', ...
'Colore en rouge les zones dont l aspect est tres different du reste, parce qu elles sont tres irregulieres. Le curseur regle la severite.', ...
'Isole l objet principal, le colore et indique le pourcentage de l image qu il occupe.', ...
'Montre ou l image s ecarte de son entourage : plus c est rouge ou jaune, plus c est different.', ...
'Fait ressortir les petits details sans changer l eclairage general. Le curseur regle la force.'};
case 8
d = { ...
'Les points plus clairs que la limite deviennent blancs, les autres noirs. Le curseur place la limite.', ...
'L inverse : les points plus sombres que la limite deviennent blancs. Le curseur place la limite.', ...
'Seuls les points dont la clarte est entre deux valeurs deviennent blancs. Deux curseurs fixent le minimum et le maximum.', ...
'Divise l image en deux tons de gris : un pour les zones sombres, un pour les claires.', ...
'Divise l image en trois tons de gris selon deux limites.', ...
'Separe automatiquement l objet du fond en trouvant tout seul la meilleure limite. La valeur trouvee s affiche en bas.', ...
'Separe l objet du fond en cherchant le creux entre les deux grands groupes de tons de l image.', ...
'Separe l objet du fond en ajustant la limite pas a pas jusqu a ce qu elle ne bouge plus.', ...
'Vous cliquez sur un point de l objet (dans l image AVANT) et la zone s etend autour tant que les tons restent proches. Le curseur regle la tolerance : plus haut, la zone s etend plus loin.', ...
'Decoupe l image en blocs, de plus en plus petits quand ils ne sont pas uniformes. Chaque bloc prend sa couleur moyenne.', ...
'Part de petits blocs et fusionne les voisins qui se ressemblent.', ...
'Combine les deux : decoupe l image puis regroupe les blocs semblables pour former des zones.', ...
'Separe l objet du fond puis dessine en rouge le contour des zones.'};
case 9
d = { ...
'Additionne les deux images : le resultat est plus clair.', ...
'Retire la 2eme image de la 1ere. Ce qui est identique disparait.', ...
'Retire la 1ere image de la 2eme. Ce qui est identique disparait.', ...
'Montre ce qui a change entre les deux images : plus c est clair, plus la difference est grande.', ...
'Fond les deux images l une dans l autre. Le curseur regle la part de la 1ere image.', ...
'Multiplie les deux images. Utile avec une image noir et blanc qui sert de masque pour cacher des zones.', ...
'Garde pour chaque point le plus clair des deux images.', ...
'Garde pour chaque point le plus sombre des deux images.', ...
'Pour des images noir et blanc : un point est blanc s il est blanc dans l une ou dans l autre.', ...
'Pour des images noir et blanc : un point est blanc seulement s il est blanc dans les deux.', ...
'Inverse le noir et le blanc de la 1ere image. N a pas besoin de 2eme image.', ...
'Pour des images noir et blanc : un point est blanc s il est blanc dans une seule des deux images.', ...
'Dessine en blanc les contours de la 2eme image par-dessus la 1ere.'};
end
if i >= 1 && i <= numel(d), s = d{i}; else s = ''; end
end

function L = simpleInfo(H,k,i)
% panneau d information du mode Simple : mots de tous les jours, sans formules ni commandes
str = get(H.pop{k},'String'); v = get(H.pop{k},'Value');
if iscell(str), nm = str{min(v,numel(str))}; else nm = 'Operation'; end
L = {upper(nm); ''; simpleDesc(k,i)};
if k == 2
    L = [L; {''}; {'But : abimer l image expres pour voir ensuite quel filtre la repare le mieux (module Filtres).'}];
elseif k == 3 && i ~= 13
    L = [L; {''}; {'Astuce : plus la taille du masque est grande, plus l effet est fort (mais moins il reste de details).'}];
elseif k == 6
    L = [L; {''}; {'Astuce : la forme et la taille de l element structurant reglent la puissance de l effet.'}];
elseif k == 7
    L = [L; {''}; {'Outil pedagogique, pas un diagnostic medical.'}];
end
L = [L; {''}; {'Envie des details techniques ? Passez en Mode Expert (bouton en haut a gauche).'}];
L = L(:);
end

% =====================================================================
%  ASSISTANT UNIQUE : usage (profil) -> image -> diagnostic -> solutions
% =====================================================================
function cbGuide(src,~)
H = guidata(src); openGuide(H);
end

function g = profGoals(p)
% objectifs proposes (et leur ordre) selon l usage ; 1 ameliorer, 2 contours, 3 separer, 4 reperer
switch p
    case 1, g = [1 3];
    case 2, g = [1 4 3 2];
    case 3, g = [2 3 1 4];
    otherwise, g = [1 2 3 4];
end
end

function openGuide(H)
if guideAlive(H)
    f = H.wiz; set(f,'Visible','on'); figure(f); guideRefresh(f); return;
end
C = H.C;
f = figure('Name','Assistant ImageLab','NumberTitle','off','MenuBar','none','ToolBar','none', ...
    'Color',C.bg,'Units','pixels','Position',[60 60 560 640],'Tag','ImageLabGuide');
W.main = H.fig; W.goal = 0; W.ids = []; W.pc = [1 3 8];
W.D = struct('lines',{{}},'rec',[],'F',[]);
uicontrol('Parent',f,'Style','text','Units','normalized','Position',[0.04 0.935 0.92 0.05],'String','ASSISTANT', ...
    'FontSize',16,'FontWeight','bold','BackgroundColor',C.bg,'ForegroundColor',C.title,'HorizontalAlignment','left');
uicontrol('Parent',f,'Style','text','Units','normalized','Position',[0.04 0.903 0.92 0.03], ...
    'String','A quoi sert votre image ?','FontSize',10,'FontWeight','bold','BackgroundColor',C.bg, ...
    'ForegroundColor',C.txt,'HorizontalAlignment','left');
cl = {'Photo','Medical / science','Objets et formes'};
for q = 1:3
    [nm,sh,ds] = profInfo(q); %#ok<ASGLU>
    W.chip(q) = uicontrol('Parent',f,'Style','pushbutton','Units','normalized', ...
        'Position',[0.04+(q-1)*0.315 0.842 0.295 0.055],'String',cl{q},'FontSize',9,'BackgroundColor',C.panel2, ...
        'ForegroundColor',C.dark,'Callback',{@cbGuideProfile,q},'TooltipString',ds);
end
% zone de message (etapes 1 et 2)
W.msg = uicontrol('Parent',f,'Style','edit','Max',2,'Min',0,'Units','normalized','Position',[0.04 0.52 0.92 0.28], ...
    'String','','HorizontalAlignment','left','Enable','inactive','BackgroundColor',C.cream, ...
    'ForegroundColor',C.dark,'FontSize',10);
W.btnLoad = uicontrol('Parent',f,'Style','pushbutton','Units','normalized','Position',[0.04 0.40 0.92 0.08], ...
    'String','Charger une image','FontWeight','bold','FontSize',10,'BackgroundColor',C.mod(1,:), ...
    'ForegroundColor',C.dark,'Callback',@cbGuideLoad);
W.btnSamp = uicontrol('Parent',f,'Style','pushbutton','Units','normalized','Position',[0.04 0.30 0.92 0.08], ...
    'String','Essayer avec une image d exemple','FontSize',10,'BackgroundColor',C.panel2, ...
    'ForegroundColor',C.dark,'Callback',@cbGuideSample);
W.grpLoad = [W.btnLoad W.btnSamp];
% zone image chargee : diagnostic, objectifs, solutions
h1 = uicontrol('Parent',f,'Style','text','Units','normalized','Position',[0.04 0.805 0.92 0.03], ...
    'String','Ce que je vois dans votre image :','FontSize',9,'BackgroundColor',C.bg,'ForegroundColor',C.muted, ...
    'HorizontalAlignment','left');
W.diag = uicontrol('Parent',f,'Style','edit','Max',2,'Min',0,'Units','normalized','Position',[0.04 0.615 0.92 0.19], ...
    'String','','HorizontalAlignment','left','Enable','inactive','BackgroundColor',C.cream, ...
    'ForegroundColor',C.dark,'FontSize',9);
h2 = uicontrol('Parent',f,'Style','text','Units','normalized','Position',[0.04 0.575 0.92 0.035], ...
    'String','Que voulez-vous faire ?','FontSize',11,'FontWeight','bold','BackgroundColor',C.bg, ...
    'ForegroundColor',C.txt,'HorizontalAlignment','left');
auto = uicontrol('Parent',f,'Style','pushbutton','Units','normalized','Position',[0.04 0.500 0.92 0.065], ...
    'String','Amelioration automatique (je ne sais pas par ou commencer)','FontWeight','bold','FontSize',9, ...
    'BackgroundColor',C.mod(3,:),'ForegroundColor',C.dark,'Callback',@cbGuideAuto, ...
    'TooltipString','Applique la solution la plus adaptee au probleme detecte');
gl = {'Ameliorer mon image','Trouver contours et objets','Separer objet et fond','Reperer et mesurer'};
gc = [3 4 8 7];
for g = 1:4
    W.goalBtn(g) = uicontrol('Parent',f,'Style','pushbutton','Units','normalized','Position',[0.04 0.425 0.45 0.065], ...
        'String',gl{g},'FontWeight','bold','FontSize',9,'BackgroundColor',C.mod(gc(g),:),'ForegroundColor',C.dark, ...
        'Callback',{@cbGuideGoal,g});
end
h3 = uicontrol('Parent',f,'Style','text','Units','normalized','Position',[0.04 0.315 0.92 0.03], ...
    'String','Solutions proposees (* = conseillee pour votre image) :','FontSize',9,'BackgroundColor',C.bg, ...
    'ForegroundColor',C.muted,'HorizontalAlignment','left');
W.lst = uicontrol('Parent',f,'Style','listbox','Units','normalized','Position',[0.04 0.185 0.92 0.13], ...
    'String',{' '},'BackgroundColor','w','FontSize',9,'Callback',@cbGuideSel);
W.desc = uicontrol('Parent',f,'Style','edit','Max',2,'Min',0,'Units','normalized','Position',[0.04 0.09 0.92 0.09], ...
    'String','','HorizontalAlignment','left','Enable','inactive','BackgroundColor',C.cream, ...
    'ForegroundColor',C.dark,'FontSize',9);
W.run = uicontrol('Parent',f,'Style','pushbutton','Units','normalized','Position',[0.04 0.01 0.55 0.07], ...
    'String','Lancer cette solution','FontWeight','bold','FontSize',10,'BackgroundColor',C.mod(1,:), ...
    'ForegroundColor',C.dark,'Callback',@cbGuideRun,'TooltipString','Le resultat s affiche dans APRES (fenetre principale)');
uicontrol('Parent',f,'Style','pushbutton','Units','normalized','Position',[0.61 0.01 0.35 0.07], ...
    'String','Fermer (explorer librement)','FontSize',9,'BackgroundColor',C.panel2,'ForegroundColor',C.txt, ...
    'Callback',@cbGuideClose);
W.grpImg = [h1 W.diag h2 auto W.goalBtn h3 W.lst W.desc W.run];
guidata(f,W);
H.wiz = f; guidata(H.fig,H);
guideRefresh(f);
end

function guideRefresh(f)
% 3 etats : (1) usage non choisi  (2) usage choisi, pas d image  (3) usage + image -> diagnostic et solutions
W = guidata(f); H = guidata(W.main); p = H.profile; has = ~isempty(H.S.orig); C = H.C;
for q = 1:3
    if q == p
        set(W.chip(q),'BackgroundColor',C.mod(W.pc(q),:),'FontWeight','bold');
    else
        set(W.chip(q),'BackgroundColor',C.panel2,'FontWeight','normal');
    end
end
set(W.grpImg,'Visible','off'); set(W.grpLoad,'Visible','off'); set(W.msg,'Visible','off');
if p == 0
    set(W.msg,'Visible','on','String',{'Etape 1 : choisissez ci-dessus l usage de votre image.','', ...
        'L application n affichera alors que les outils utiles pour vous.','', ...
        'Vous pourrez changer d usage a tout moment, ici.'});
elseif ~has
    nm = profInfo(p);
    set(W.msg,'Visible','on','String',{['Usage : ' nm '.'],'','Etape 2 : chargez une image pour que je l analyse.'});
    set(W.grpLoad,'Visible','on');
else
    W.D = diagnose(H.S.work.img); set(W.diag,'String',W.D.lines);
    set(W.grpImg,'Visible','on'); order = profGoals(p);
    for g = 1:4
        j = find(order == g,1);
        if isempty(j)
            set(W.goalBtn(g),'Visible','off');
        else
            set(W.goalBtn(g),'Position',[0.04 + 0.47*mod(j-1,2) 0.425 - 0.075*floor((j-1)/2) 0.45 0.065]);
        end
    end
    guidata(f,W); guideGoal(f,0); return;
end
guidata(f,W);
end

function cbGuideProfile(src,~,q)
f = get(src,'Parent'); W = guidata(f); H = guidata(W.main);
H = setProfile(H,q); guidata(H.fig,H); guideRefresh(f);
nm = profInfo(q); setStat(H,['Usage "' nm '" : seuls les modules utiles sont affiches dans la barre laterale.']);
end

function cbGuideLoad(src,~)
f = get(src,'Parent'); W = guidata(f); cbLoad(W.main,[]);
end
function cbGuideSample(src,~)
f = get(src,'Parent'); W = guidata(f); cbSample(W.main,[]);
end
