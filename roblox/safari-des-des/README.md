# 🎲 Safari des dés (jeu Roblox)

Tu t'entraînes pour tirer plus loin, tu lances des dés (leurs faces se multiplient = ta chance) et tu gagnes des animaux qui rapportent de l'argent.

## L'ouvrir
1. Roblox Studio → **File → Open from File…** → `SafariDesDes.rbxl` (pas « Import »).
2. **F5** pour jouer.

## Ce qu'il y a dedans
- 6 zones, 18 animaux × 8 raretés, 6 armes, album de 144 cases
- Golem de Dés : boss à battre ensemble toutes les 7 minutes environ
- Roue gratuite, 7 cadeaux de temps de jeu, récompense sur 7 jours, défis du jour, 10 gemmes cachées
- Codes : `SAFARI`, `DES`, `ROBLOX`
- Renaissance, classement mondial, animaux qui suivent, argent gagné hors ligne, week-end ×2
- Réglages : sons, animaux, effets (pour les petits téléphones)

## Boutique Robux
1. Publie le jeu, puis crée les Passes et les Developer Products sur create.roblox.com → Monetization.
2. Colle chaque numéro dans `ReplicatedStorage > Config > C.SHOP` (à la place de `id = 0`) et mets le même prix.
Tant que l'ID vaut 0, le bouton affiche « Bientôt ».

## Règles à garder
- Pas de mise, pas de jetons, pas de casino : Roblox l'interdit ou le classe 13+.
- Le serveur décide de tout. Si une sauvegarde n'a pas pu être chargée, on ne l'écrase jamais.
- Pas de marques ni de personnages connus.

## Fabriquer et vérifier
Outils : [lune](https://github.com/lune-org/lune) et [luau-lsp](https://github.com/JohnnyMorganz/luau-lsp).
```
lune run build.luau                    # fabrique SafariDesDes.rbxl
cd outils && ln -sf ../SafariDesDes.rbxl . && lune run sim.luau   # joue une partie complète (30 s)
node view.js && node carte.js          # dessine les écrans et la carte
```
