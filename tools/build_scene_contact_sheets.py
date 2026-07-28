"""Build compact review sheets from native Cocos scene captures."""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


ROOT = Path(__file__).parents[1]
CAPTURES = ROOT / "_test_output" / "screenshots"
OUTPUT = ROOT / "_test_output" / "review"

GROUPS = {
    "01_core": (
        "MainScene", "RecruitScene", "RecruitBannerScene", "RosterScene",
        "GalleryScene", "CharacterDetailScene", "FormationScene", "InventoryScene",
        "ShopScene", "QuestsScene", "BattleScene", "ExploreScene",
    ),
    "02_modes_events": (
        "ModesScene", "ArenaScene", "CampaignScene", "WorldBossScene",
        "TrialTowerScene", "FactionWarScene", "EventsScene", "WeeklyLoginScene",
        "MonthlyLoginScene", "EventRouletteScene", "EventEggsScene", "EventRpsScene",
        "EventDiceScene", "EventHammerScene", "EventFindPrizeScene", "EventHiLoScene",
        "EventLuckyCatScene", "EventTreasureScene",
    ),
    "03_social_system": (
        "ProfileScene", "SettingsScene", "MailScene", "FriendsScene",
        "GuildScene", "ChatScene", "RankingScene", "BondsScene",
        "EquipmentScene", "DisassembleScene", "MiningScene", "BellyMarketScene",
        "LoginScene", "PlayScene",
    ),
}


def label_font(size: int) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    candidates = (
        Path(r"C:\Windows\Fonts\segoeuib.ttf"),
        Path(r"C:\Windows\Fonts\arialbd.ttf"),
    )
    for candidate in candidates:
        if candidate.exists():
            return ImageFont.truetype(str(candidate), size)
    return ImageFont.load_default()


def build_sheet(name: str, scenes: tuple[str, ...]) -> Path:
    columns = 3
    thumb_width, thumb_height = 320, 214
    caption_height = 28
    rows = (len(scenes) + columns - 1) // columns
    canvas = Image.new(
        "RGB",
        (columns * thumb_width, rows * (thumb_height + caption_height)),
        (18, 20, 26),
    )
    draw = ImageDraw.Draw(canvas)
    font = label_font(16)
    for index, scene in enumerate(scenes):
        path = CAPTURES / f"{scene}.png"
        column = index % columns
        row = index // columns
        x = column * thumb_width
        y = row * (thumb_height + caption_height)
        if path.exists():
            image = Image.open(path).convert("RGB")
            image.thumbnail((thumb_width, thumb_height), Image.Resampling.LANCZOS)
            canvas.paste(image, (x + (thumb_width - image.width) // 2, y))
        else:
            draw.rectangle((x, y, x + thumb_width - 1, y + thumb_height - 1), fill=(38, 20, 24))
            draw.text((x + 12, y + 92), "CAPTURA AUSENTE", font=font, fill=(255, 150, 150))
        draw.rectangle(
            (x, y + thumb_height, x + thumb_width - 1, y + thumb_height + caption_height - 1),
            fill=(9, 10, 14),
        )
        draw.text((x + 10, y + thumb_height + 4), scene, font=font, fill=(245, 241, 230))
    OUTPUT.mkdir(parents=True, exist_ok=True)
    result = OUTPUT / f"{name}.png"
    canvas.save(result, optimize=True)
    return result


def main() -> None:
    for name, scenes in GROUPS.items():
        print(build_sheet(name, scenes))


if __name__ == "__main__":
    main()
