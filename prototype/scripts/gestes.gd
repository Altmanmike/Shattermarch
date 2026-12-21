extends RefCounted
## Gestes et allures des héros, en plus des animations de Meshy. Joués par posture.gd.
## Une pose est une liste de [os, axe, degrés], ajoutés à la garde du héros. Axes du personnage :
##   X : négatif = le membre se lève vers l'avant, le buste se penche en arrière ; positif = l'inverse
##   Y : bras droit positif = s'écarte du corps, bras gauche négatif = s'écarte ; buste positif = penche à gauche
##   Z : positif = tourne vers la gauche du héros
## Une compétence : [[seconde, pose], …]. Les jambes ne suivent le geste que si le héros est presque immobile.

const FLECHI := [["LeftUpLeg", "X", -42], ["LeftLeg", "X", 66], ["LeftFoot", "X", -24], ["RightUpLeg", "X", -30], ["RightLeg", "X", 62], ["RightFoot", "X", -32]]
const ACCROUPI := [["LeftUpLeg", "X", -78], ["LeftLeg", "X", 98], ["LeftFoot", "X", -20], ["RightUpLeg", "X", -28], ["RightLeg", "X", 96], ["RightFoot", "X", -40]]
const FENTE := [["LeftUpLeg", "X", -44], ["LeftLeg", "X", 48], ["RightUpLeg", "X", 26], ["RightLeg", "X", 18]]
const ELAN := [["Spine02", "X", 14], ["neck", "X", -10], ["RightArm", "X", 12], ["RightHand", "X", 54], ["LeftForeArm", "X", -8]]

static var G := {
	"rugmar": [
		# Mur : les deux bras levés, puis abattus
		[[0.0, []], [0.24, [["Spine01", "X", -14], ["RightArm", "X", -78], ["LeftArm", "X", -66], ["Head", "X", -8]]],
			[0.42, FLECHI + [["Spine01", "X", 26], ["RightArm", "X", 14], ["LeftArm", "X", 14], ["Head", "X", -12]]],
			[0.8, FLECHI + [["Spine01", "X", 22], ["RightArm", "X", 14], ["LeftArm", "X", 14], ["Head", "X", -12]]], [1.1, []]],
		# Charge : l'épaule et la herse devant
		[[0.0, []], [0.12, FENTE + [["Spine01", "X", 28], ["Spine01", "Z", -26], ["LeftArm", "X", -34], ["RightArm", "X", 46], ["Head", "Z", 24]]],
			[0.7, FENTE + [["Spine01", "X", 28], ["Spine01", "Z", -26], ["LeftArm", "X", -34], ["RightArm", "X", 46], ["Head", "Z", 24]]], [0.95, []]],
		# Bouclier : il plante la herse
		[[0.0, []], [0.2, [["Spine01", "X", -8], ["Spine01", "Z", -14], ["LeftArm", "X", -74]]],
			[0.38, FLECHI + [["Spine01", "X", 20], ["Spine01", "Z", 10], ["LeftArm", "X", -12], ["LeftForeArm", "X", 24]]],
			[0.75, FLECHI + [["Spine01", "X", 18], ["Spine01", "Z", 10], ["LeftArm", "X", -12], ["LeftForeArm", "X", 24]]], [1.0, []]],
		# Arène : il rugit, puis frappe le sol
		[[0.0, []], [0.35, [["Spine01", "X", -20], ["Head", "X", -20], ["RightArm", "X", -96], ["RightArm", "Y", 34], ["LeftArm", "X", -96], ["LeftArm", "Y", -34]]],
			[0.55, ACCROUPI + [["Spine01", "X", 34], ["RightArm", "X", 10], ["LeftArm", "X", 10], ["Head", "X", -20]]],
			[1.05, ACCROUPI + [["Spine01", "X", 30], ["RightArm", "X", 10], ["LeftArm", "X", 10], ["Head", "X", -20]]], [1.4, []]]],
	"seve": [
		# Lien : la main passe d'un allié à l'autre
		[[0.0, []], [0.2, [["Spine01", "Z", -10], ["LeftArm", "X", -78], ["LeftForeArm", "X", 4], ["LeftArm", "Z", -28]]],
			[0.55, [["Spine01", "Z", 12], ["LeftArm", "X", -78], ["LeftForeArm", "X", 4], ["LeftArm", "Z", 44]]], [0.9, []]],
		# Racines : le bâton frappe le sol
		[[0.0, []], [0.24, [["Spine01", "X", -6], ["RightArm", "X", -56], ["RightHand", "X", 60], ["LeftArm", "X", -30], ["LeftArm", "Y", -26]]],
			[0.4, FLECHI + [["Spine01", "X", 14], ["RightArm", "X", 4], ["RightForeArm", "X", 20], ["RightHand", "X", -38], ["LeftArm", "X", -24], ["LeftArm", "Y", -40]]],
			[0.8, FLECHI + [["Spine01", "X", 12], ["RightArm", "X", 4], ["RightForeArm", "X", 20], ["RightHand", "X", -36], ["LeftArm", "X", -24], ["LeftArm", "Y", -40]]], [1.1, []]],
		# Appel : elle tend la main et ramène à elle
		[[0.0, []], [0.18, [["Spine01", "X", 14], ["LeftArm", "X", -84], ["LeftForeArm", "X", 14]]], [0.32, [["Spine01", "X", 14], ["LeftArm", "X", -84], ["LeftForeArm", "X", 14]]],
			[0.52, [["Spine01", "X", -12], ["Spine01", "Z", 16], ["LeftArm", "X", 6], ["LeftForeArm", "X", -92]]], [0.9, []]],
		# Cercle : les bras vers le ciel
		[[0.0, []], [0.4, [["Spine01", "X", -12], ["Head", "X", -18], ["RightArm", "X", -84], ["RightArm", "Y", 14], ["RightHand", "X", 78], ["LeftArm", "X", -132], ["LeftArm", "Y", -20]]],
			[1.1, [["Spine01", "X", -14], ["Head", "X", -20], ["RightArm", "X", -88], ["RightArm", "Y", 14], ["RightHand", "X", 82], ["LeftArm", "X", -138], ["LeftArm", "Y", -26]]], [1.5, []]]],
	"orsane": [
		# Faucon : elle le lance du bras gauche
		[[0.0, []], [0.14, [["Spine01", "Z", 14], ["LeftArm", "X", 20]]],
			[0.32, [["Spine01", "Z", -16], ["Spine01", "X", -8], ["LeftArm", "X", -66], ["LeftArm", "Z", 26], ["LeftForeArm", "X", 20], ["Head", "X", -12]]],
			[0.7, [["Spine01", "Z", -16], ["Spine01", "X", -8], ["LeftArm", "X", -70], ["LeftArm", "Z", 26], ["LeftForeArm", "X", 20], ["Head", "X", -14]]], [1.0, []]],
		# Grappin : le recul, puis le câble la tire
		[[0.0, []], [0.05, [["Spine01", "X", -14], ["RightArm", "X", -14], ["LeftArm", "X", -14]]],
			[0.22, FENTE + [["Spine01", "X", 16], ["RightArm", "X", -22], ["LeftArm", "X", -22]]], [0.55, FENTE + [["Spine01", "X", 16], ["RightArm", "X", -22], ["LeftArm", "X", -22]]], [0.8, []]],
		# Collet : posé accroupie
		[[0.0, []], [0.25, ACCROUPI + [["Spine01", "X", 34], ["LeftArm", "X", 20], ["LeftForeArm", "X", 54], ["Head", "X", -10]]],
			[0.6, ACCROUPI + [["Spine01", "X", 36], ["LeftArm", "X", 14], ["LeftForeArm", "X", 60], ["Head", "X", -10]]], [0.9, []]],
		# Carreau : elle vise, puis gros recul
		[[0.0, []], [0.2, FENTE + [["Spine01", "X", 8], ["RightArm", "X", -16], ["LeftArm", "X", -16]]], [0.68, FENTE + [["Spine01", "X", 8], ["RightArm", "X", -16], ["LeftArm", "X", -16]]],
			[0.74, FENTE + [["Spine01", "X", -14], ["RightArm", "X", -6], ["LeftArm", "X", -6], ["Head", "X", 8]]], [1.25, []]]],
	"vesk": [
		# Ombre : bras croisés, puis ouverts
		[[0.0, []], [0.12, FLECHI + [["Spine01", "X", 22], ["RightArm", "Z", 40], ["LeftArm", "Z", -40]]], [0.3, [["Spine01", "X", -10], ["RightArm", "Y", 52], ["LeftArm", "Y", -52], ["Head", "X", 8]]], [0.65, []]],
		# Brume : le fumigène au sol
		[[0.0, []], [0.12, [["Spine01", "X", -8], ["LeftArm", "X", -92]]],
			[0.24, ACCROUPI + [["Spine01", "X", 30], ["LeftArm", "X", 24], ["LeftForeArm", "X", 34], ["RightArm", "X", 44], ["Head", "X", -20]]],
			[0.55, ACCROUPI + [["Spine01", "X", 28], ["LeftArm", "X", 24], ["LeftForeArm", "X", 34], ["RightArm", "X", 44], ["Head", "X", -20]]], [0.85, []]],
		# Frappe : les deux lames en avant
		[[0.0, []], [0.08, [["Spine01", "X", 10], ["RightArm", "X", 48], ["LeftArm", "X", 48]]],
			[0.2, FENTE + [["Spine01", "X", 30], ["RightArm", "X", -52], ["RightForeArm", "X", 40], ["RightHand", "X", 40], ["LeftArm", "X", -52], ["LeftForeArm", "X", 34], ["LeftHand", "X", 40], ["Head", "X", -20]]],
			[0.42, FENTE + [["Spine01", "X", 28], ["RightArm", "X", -48], ["RightForeArm", "X", 40], ["RightHand", "X", 40], ["LeftArm", "X", -48], ["LeftForeArm", "X", 34], ["LeftHand", "X", 40], ["Head", "X", -20]]], [0.68, []]],
		# Chasse : trois coups enchaînés
		[[0.0, []], [0.1, FLECHI + [["Spine01", "Z", 46], ["RightArm", "X", -40], ["RightArm", "Z", 30], ["LeftArm", "X", 40]]],
			[0.24, FENTE + [["Spine01", "Z", -50], ["Spine01", "X", 12], ["RightArm", "X", -30], ["RightArm", "Z", -50], ["LeftArm", "X", -40]]],
			[0.38, FENTE + [["Spine01", "Z", 50], ["Spine01", "X", 12], ["LeftArm", "X", -30], ["LeftArm", "Z", 50], ["RightArm", "X", 30]]],
			[0.54, FENTE + [["Spine01", "X", 30], ["RightArm", "X", -56], ["RightForeArm", "X", 40], ["LeftArm", "X", -56], ["LeftForeArm", "X", 34], ["Head", "X", -20]]], [0.95, []]]],
	"tobrec": [
		# Tunnel : il creuse
		[[0.0, []], [0.18, ACCROUPI + [["Spine01", "X", 40], ["Spine01", "Z", 18], ["LeftArm", "X", -10], ["LeftForeArm", "X", 40], ["Head", "X", -14]]],
			[0.36, ACCROUPI + [["Spine01", "X", 30], ["Spine01", "Z", -18], ["LeftArm", "X", 46], ["LeftForeArm", "X", 20]]],
			[0.54, ACCROUPI + [["Spine01", "X", 40], ["Spine01", "Z", 18], ["LeftArm", "X", -10], ["LeftForeArm", "X", 40], ["Head", "X", -14]]],
			[0.72, ACCROUPI + [["Spine01", "X", 30], ["Spine01", "Z", -18], ["LeftArm", "X", 46], ["LeftForeArm", "X", 20]]], [1.05, []]],
		# Mortier : posé, puis il appelle les autres
		[[0.0, []], [0.25, ACCROUPI + [["Spine01", "X", 32], ["LeftArm", "X", -16], ["LeftForeArm", "X", 40]]], [0.5, ACCROUPI + [["Spine01", "X", 32], ["LeftArm", "X", -16], ["LeftForeArm", "X", 40]]],
			[0.8, [["Spine01", "X", -8], ["LeftArm", "X", -120], ["Head", "X", -8]]], [1.2, []]],
		# Bombe : collée du plat de la main
		[[0.0, []], [0.12, [["Spine01", "Z", 22], ["LeftArm", "X", 34]]], [0.26, FENTE + [["Spine01", "Z", -22], ["Spine01", "X", 16], ["LeftArm", "X", -62], ["LeftForeArm", "X", 26]]],
			[0.5, FENTE + [["Spine01", "Z", -22], ["Spine01", "X", 16], ["LeftArm", "X", -62], ["LeftForeArm", "X", 26]]], [0.8, []]],
		# Foreuse : il tire le lanceur, puis montre la route
		[[0.0, []], [0.25, FLECHI + [["Spine01", "X", 22], ["Spine01", "Z", -16], ["LeftArm", "X", -30], ["LeftForeArm", "X", 20]]],
			[0.42, [["Spine01", "X", -10], ["Spine01", "Z", 30], ["LeftArm", "X", 40], ["LeftArm", "Y", -30], ["LeftForeArm", "X", -50]]],
			[0.62, FENTE + [["Spine01", "X", 12], ["Spine01", "Z", -14], ["LeftArm", "X", -74], ["LeftForeArm", "X", 26]]],
			[1.1, FENTE + [["Spine01", "X", 12], ["Spine01", "Z", -14], ["LeftArm", "X", -74], ["LeftForeArm", "X", 26]]], [1.4, []]]],
	"brannoc": [
		[],
		# Dresse : accroupi, la main tendue
		[[0.0, []], [0.3, ACCROUPI + [["Spine01", "X", 16], ["LeftArm", "X", -46], ["LeftForeArm", "X", 10], ["Head", "X", 4]]],
			[0.95, ACCROUPI + [["Spine01", "X", 18], ["LeftArm", "X", -52], ["LeftForeArm", "X", 14], ["Head", "X", 4]]], [1.3, []]],
		# Sentinelle : il montre l'endroit
		[[0.0, []], [0.16, [["Spine01", "Z", 12], ["LeftArm", "X", 14], ["LeftForeArm", "X", -50]]], [0.32, [["Spine01", "Z", -16], ["LeftArm", "X", -80], ["LeftForeArm", "X", 14]]],
			[0.75, [["Spine01", "Z", -16], ["LeftArm", "X", -80], ["LeftForeArm", "X", 14]]], [1.0, []]],
		# Meute : il hurle avec ses bêtes
		[[0.0, []], [0.35, [["Spine01", "X", -18], ["Head", "X", -28], ["RightArm", "X", -88], ["RightHand", "X", 84], ["LeftArm", "Y", -58], ["LeftArm", "X", -20]]],
			[1.0, [["Spine01", "X", -20], ["Head", "X", -32], ["RightArm", "X", -94], ["RightHand", "X", 90], ["LeftArm", "Y", -64], ["LeftArm", "X", -20]]], [1.4, []]]],
	"isaude": [
		[],
		# Bond : ramassée, dressée, puis la réception
		[[0.0, []], [0.14, [["Spine02", "X", 22], ["neck", "X", -10]]], [0.34, [["Spine02", "X", -16], ["LeftArm", "X", -24], ["RightArm", "X", -20], ["RightHand", "X", 20]]],
			[0.75, [["Spine02", "X", -10], ["LeftArm", "X", -20], ["RightArm", "X", -14], ["RightHand", "X", 14]]], [1.0, [["Spine02", "X", 16], ["neck", "X", -8]]], [1.3, []]],
		# En croupe : elle attrape un allié et le hisse
		[[0.0, []], [0.22, [["Spine02", "Y", 24], ["Spine02", "Z", 20], ["LeftArm", "Y", -20], ["LeftForeArm", "X", 44], ["Head", "Z", 20]]],
			[0.4, [["Spine02", "Y", 26], ["Spine02", "Z", 20], ["LeftArm", "Y", -20], ["LeftForeArm", "X", 44], ["Head", "Z", 20]]],
			[0.65, [["Spine02", "Y", -10], ["Spine02", "Z", 24], ["LeftArm", "X", 30], ["LeftForeArm", "X", -20]]], [1.0, []]],
		# Chevauchée : la lance au ciel, puis la charge
		[[0.0, []], [0.35, [["Spine02", "X", -10], ["Head", "X", -10], ["RightArm", "X", -84], ["RightHand", "X", 84]]],
			[0.8, [["Spine02", "X", -12], ["Head", "X", -12], ["RightArm", "X", -92], ["RightHand", "X", 92]]], [1.05, ELAN], [1.5, ELAN], [1.8, []]]],
	"quill": [
		# Reflet : il envoie son double d'un revers
		[[0.0, []], [0.18, [["Spine01", "Z", 24], ["RightArm", "X", -30], ["RightArm", "Z", 40]]],
			[0.4, [["Spine01", "Z", -20], ["Spine01", "X", 12], ["RightArm", "X", -54], ["RightArm", "Z", -36], ["RightForeArm", "X", 36], ["RightHand", "X", 30], ["LeftArm", "X", 30]]],
			[0.7, [["Spine01", "Z", -20], ["Spine01", "X", 12], ["RightArm", "X", -54], ["RightArm", "Z", -36], ["RightForeArm", "X", 36], ["RightHand", "X", 30], ["LeftArm", "X", 30]]], [1.0, []]],
		# Masque : caché derrière ses éventails, puis révélé
		[[0.0, []], [0.25, [["Spine01", "X", 8], ["Head", "X", 12], ["RightArm", "X", -34], ["RightForeArm", "X", -34], ["RightForeArm", "Z", 24], ["LeftArm", "X", -34], ["LeftForeArm", "X", -40], ["LeftForeArm", "Z", -24]]],
			[0.6, [["Spine01", "X", 8], ["Head", "X", 12], ["RightArm", "X", -34], ["RightForeArm", "X", -34], ["RightForeArm", "Z", 24], ["LeftArm", "X", -34], ["LeftForeArm", "X", -40], ["LeftForeArm", "Z", -24]]],
			[0.8, [["Spine01", "X", -8], ["Head", "X", -10], ["RightArm", "Y", 46], ["LeftArm", "Y", -46]]], [1.1, []]],
		# Leurre : une révérence qui pose le piège
		[[0.0, []], [0.2, [["Spine01", "Z", -18], ["LeftArm", "X", -30], ["LeftArm", "Z", -40]]],
			[0.42, FLECHI + [["Spine01", "Z", 16], ["Spine01", "X", 16], ["LeftArm", "X", -40], ["LeftArm", "Z", 40], ["LeftForeArm", "X", 34]]],
			[0.7, FLECHI + [["Spine01", "Z", 16], ["Spine01", "X", 16], ["LeftArm", "X", -40], ["LeftArm", "Z", 40], ["LeftForeArm", "X", 34]]], [1.0, []]],
		[]],
	"hjarn": [
		# Nappe : la paume balaie le sol
		[[0.0, []], [0.22, FLECHI + [["Spine01", "X", 18], ["Spine01", "Z", -26], ["LeftArm", "X", -30], ["LeftArm", "Z", -34], ["LeftForeArm", "X", 20]]],
			[0.6, FLECHI + [["Spine01", "X", 18], ["Spine01", "Z", 28], ["LeftArm", "X", -36], ["LeftArm", "Z", 44], ["LeftForeArm", "X", 20]]], [0.95, []]],
		# Pont : il soulève la glace
		[[0.0, []], [0.22, FLECHI + [["Spine01", "X", 24], ["LeftArm", "X", 6], ["LeftForeArm", "X", 26]]], [0.6, [["Spine01", "X", -10], ["Head", "X", -10], ["LeftArm", "X", -124], ["LeftForeArm", "X", 6]]],
			[0.9, [["Spine01", "X", -10], ["Head", "X", -10], ["LeftArm", "X", -124], ["LeftForeArm", "X", 6]]], [1.2, []]],
		# Gel : la main tendue se referme
		[[0.0, []], [0.2, [["Spine01", "Z", -14], ["LeftArm", "X", -80], ["LeftForeArm", "X", 16]]], [0.5, [["Spine01", "Z", -14], ["LeftArm", "X", -84], ["LeftForeArm", "X", 16]]],
			[0.68, [["Spine01", "Z", 14], ["Spine01", "X", 10], ["LeftArm", "X", -28], ["LeftForeArm", "X", -58]]], [1.0, []]],
		[]],
	"rikka": [
		# Bourse : lancée par en dessous
		[[0.0, []], [0.14, [["Spine01", "Z", 16], ["LeftArm", "X", 40], ["LeftForeArm", "X", 10]]], [0.32, [["Spine01", "Z", -14], ["Spine01", "X", 10], ["LeftArm", "X", -66], ["LeftForeArm", "X", 14]]],
			[0.5, [["Spine01", "Z", -14], ["Spine01", "X", 10], ["LeftArm", "X", -66], ["LeftForeArm", "X", 14]]], [0.8, []]],
		# Dette : « toi, tu me dois de l'or »
		[[0.0, []], [0.16, [["Spine01", "Z", -20], ["LeftArm", "X", -84], ["LeftForeArm", "X", 16], ["Head", "Z", 14]]], [0.4, [["Spine01", "Z", -20], ["LeftArm", "X", -84], ["LeftForeArm", "X", 16], ["Head", "Z", 14]]],
			[0.55, [["Spine01", "Z", -10], ["LeftArm", "X", -40], ["LeftForeArm", "X", -70]]], [0.85, []]],
		# Étal : « entrez, entrez ! »
		[[0.0, []], [0.25, [["Spine01", "X", -8], ["RightArm", "Y", 44], ["LeftArm", "Y", -56], ["LeftForeArm", "X", 10]]],
			[0.6, FLECHI + [["Spine01", "X", 22], ["RightArm", "Y", 44], ["LeftArm", "Y", -60], ["LeftForeArm", "X", 14], ["Head", "X", -16]]],
			[0.9, FLECHI + [["Spine01", "X", 22], ["RightArm", "Y", 44], ["LeftArm", "Y", -60], ["LeftForeArm", "X", 14], ["Head", "X", -16]]], [1.2, []]],
		# Contrat : elle fait signe aux soldats, puis « à l'attaque »
		[[0.0, []], [0.2, [["Spine01", "X", -8], ["LeftArm", "X", -150], ["LeftArm", "Y", -16]]], [0.38, [["Spine01", "X", -8], ["LeftArm", "X", -150], ["LeftArm", "Y", 20]]],
			[0.56, [["Spine01", "X", -8], ["LeftArm", "X", -150], ["LeftArm", "Y", -16]]], [0.74, [["Spine01", "X", -8], ["LeftArm", "X", -150], ["LeftArm", "Y", 20]]],
			[0.95, [["Spine01", "Z", -14], ["LeftArm", "X", -80], ["LeftForeArm", "X", 14]]], [1.2, [["Spine01", "Z", -14], ["LeftArm", "X", -80], ["LeftForeArm", "X", 14]]], [1.5, []]]],
}

## Compétences qui gardent l'animation « Souffle » du modèle.
const SOUFFLE := {"brannoc": [0], "isaude": [0], "quill": [3], "hjarn": [3]}

## Allure de course : « pose », ajoutée au mouvement ; « roule » : balancement du buste d'un pied sur l'autre, en degrés ; « saute » : rebond en mètres.
const ALLURE := {
	"rugmar": {"pose": [["Spine01", "X", 9], ["Head", "X", -7]], "roule": 5.0, "saute": 0.03},
	"seve": {"pose": [["Spine01", "X", 2], ["LeftArm", "Y", -10]], "roule": 1.5, "saute": 0.02},
	"orsane": {"pose": [["Spine01", "X", 7], ["Head", "X", -5]], "roule": 1.0, "saute": 0.0},
	"vesk": {"pose": [["Spine02", "X", 16], ["Spine01", "X", 12], ["neck", "X", -12], ["Head", "X", -12], ["RightArm", "X", 34], ["LeftArm", "X", 34]], "roule": 2.0, "saute": -0.02},
	"tobrec": {"pose": [["Spine01", "X", -2]], "roule": 7.0, "saute": 0.05},
	"brannoc": {"pose": [["Spine01", "X", 8], ["Head", "X", -6]], "roule": 3.0, "saute": 0.02},
	"quill": {"pose": [["Spine01", "X", -4], ["Head", "X", -4], ["RightArm", "Y", 14], ["LeftArm", "Y", -14]], "roule": 1.0, "saute": 0.0},
	"hjarn": {"pose": [["Spine01", "X", 5]], "roule": 4.0, "saute": 0.02},
	"rikka": {"pose": [["Spine01", "X", 12], ["Head", "X", -10]], "roule": 3.0, "saute": 0.05},
}

const MONTE := [["Spine01", "X", -4], ["LeftUpLeg", "X", -58], ["LeftLeg", "X", 72], ["RightUpLeg", "X", -8], ["RightLeg", "X", 42], ["RightFoot", "X", 24], ["LeftArm", "Y", -24]]
const TOMBE := [["Spine01", "X", 8], ["LeftUpLeg", "X", -34], ["LeftLeg", "X", 48], ["RightUpLeg", "X", -20], ["RightLeg", "X", 40], ["LeftArm", "Y", -42], ["RightArm", "Y", 12]]
const COUP := [["Spine01", "X", -12], ["Spine01", "Z", 10], ["Head", "X", 12]]
const MORT := [[0.0, []],
	[0.22, [["Spine01", "X", -20], ["Head", "X", -20], ["LeftArm", "Y", -40], ["RightArm", "Y", 30], ["LeftUpLeg", "X", -20], ["LeftLeg", "X", 44], ["RightUpLeg", "X", -12], ["RightLeg", "X", 40]]],
	[0.55, [["Spine01", "X", -8], ["Head", "X", 14], ["LeftArm", "Y", -64], ["RightArm", "Y", 50], ["RightForeArm", "X", 40], ["LeftUpLeg", "X", -30], ["LeftLeg", "X", 46], ["LeftUpLeg", "Y", -10], ["RightUpLeg", "X", -6], ["RightLeg", "X", 12], ["RightUpLeg", "Y", 8]]],
	[4.0, [["Spine01", "X", -4], ["Head", "X", 6], ["Head", "Z", 24], ["LeftArm", "Y", -70], ["RightArm", "Y", 54], ["RightForeArm", "X", 50], ["LeftUpLeg", "X", -26], ["LeftLeg", "X", 40], ["LeftUpLeg", "Y", -10], ["RightUpLeg", "Y", 8]]]]
