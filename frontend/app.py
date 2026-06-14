from textual.app import App, ComposeResult
from textual.widgets import Header, Footer, Static

from api import get_flags, get_configs, toggle_flag


class FlagManager(App):
    TITLE = "FlagManager"

    BINDINGS = [
        ("q", "quit", "Quit"),
        ("r", "refresh", "Refresh"),
        ("tab", "toggle_view", "Switch View"),
        ("up", "cursor_up", "Up"),
        ("down", "cursor_down", "Down"),
        ("space", "toggle_selected", "Toggle Flag"),
    ]

    CSS = """
    Screen {
        align: center middle;
    }

    #main {
        width: 95%;
        height: 95%;
        padding: 1 2;
        border: round $accent;
    }
    """

    def __init__(self):
        super().__init__()
        self.view_mode = "flags"  # "flags" or "configs"
        self.selected_index = 0
        self.flags = []
        self.configs = []

    def compose(self) -> ComposeResult:
        yield Header()
        yield Static("", id="main")
        yield Footer()

    def on_mount(self) -> None:
        self.set_interval(5, self.refresh_content)
        self.refresh_content()

    def action_refresh(self) -> None:
        self.refresh_content()

    def action_toggle_view(self) -> None:
        self.view_mode = "configs" if self.view_mode == "flags" else "flags"
        self.refresh_content()

    def action_cursor_up(self) -> None:
        if self.view_mode != "flags" or not self.flags:
            return
        self.selected_index = max(0, self.selected_index - 1)
        self.refresh_content()

    def action_cursor_down(self) -> None:
        if self.view_mode != "flags" or not self.flags:
            return
        self.selected_index = min(len(self.flags) - 1, self.selected_index + 1)
        self.refresh_content()

    def action_toggle_selected(self) -> None:
        if self.view_mode != "flags" or not self.flags:
            return

        selected_flag = self.flags[self.selected_index]
        flag_id = selected_flag.get("id")
        current_status = bool(selected_flag.get("enabled", False))

        try:
            toggle_flag(flag_id, current_status)
            self.refresh_content()
        except Exception as e:
            self._render_error(f"Failed to toggle flag:\n{e}")

    def refresh_content(self) -> None:
        main = self.query_one("#main", Static)

        try:
            self.flags = get_flags()
            self.configs = get_configs()

            if self.view_mode == "flags":
                content = self._render_flags_view()
            else:
                content = self._render_configs_view()

            main.update(content)

        except Exception as e:
            self._render_error(f"Error loading data:\n{e}")

    def _render_flags_view(self) -> str:
        lines = []
        lines.append("=" * 58)
        lines.append("🚀 FEATURE FLAG & CONFIG MANAGER")
        lines.append("=" * 58)
        lines.append("")
        lines.append("ACTIVE FLAGS:")
        lines.append("")

        if not self.flags:
            lines.append("No flags found.")
        else:
            for i, flag in enumerate(self.flags):
                status = "ON" if flag.get("enabled", False) else "OFF"
                flag_id = flag.get("id", "")
                key = flag.get("key", "unknown")

                cursor = ">" if i == self.selected_index else " "
                lines.append(f"{cursor} [{flag_id}] {key:<22} : [{status}]")

        lines.append("")
        lines.append("CONFIG VARIABLES:")
        lines.append("")

        if not self.configs:
            lines.append("No configs found.")
        else:
            for config in self.configs:
                key = config.get("key", "unknown")
                value = config.get("value", "")
                lines.append(f"- {key:<22} : {value}")

        lines.append("")
        lines.append("=" * 58)
        lines.append("[↑/↓] Select Flag  |  [Space] Toggle Flag  |  [Tab] Switch View  |  [R] Refresh  |  [Q] Quit")
        lines.append("=" * 58)

        return "\n".join(lines)

    def _render_configs_view(self) -> str:
        lines = []
        lines.append("=" * 58)
        lines.append("🚀 FEATURE FLAG & CONFIG MANAGER")
        lines.append("=" * 58)
        lines.append("")
        lines.append("CONFIG VARIABLES:")
        lines.append("")

        if not self.configs:
            lines.append("No configs found.")
        else:
            for config in self.configs:
                key = config.get("key", "unknown")
                value = config.get("value", "")
                value_type = config.get("value_type", "")
                lines.append(f"- {key:<22} : {value}   ({value_type})")

        lines.append("")
        lines.append("ACTIVE FLAGS:")
        lines.append("")

        if not self.flags:
            lines.append("No flags found.")
        else:
            for i, flag in enumerate(self.flags):
                status = "ON" if flag.get("enabled", False) else "OFF"
                flag_id = flag.get("id", "")
                key = flag.get("key", "unknown")
                cursor = ">" if i == self.selected_index else " "
                lines.append(f"{cursor} [{flag_id}] {key:<22} : [{status}]")

        lines.append("")
        lines.append("=" * 58)
        lines.append("[↑/↓] Select Flag  |  [Space] Toggle Flag  |  [Tab] Switch View  |  [R] Refresh  |  [Q] Quit")
        lines.append("=" * 58)

        return "\n".join(lines)

    def _render_error(self, message: str) -> None:
        main = self.query_one("#main", Static)
        main.update(
            "🚀 FEATURE FLAG & CONFIG MANAGER\n\n"
            f"{message}\n\n"
            "Check that the FastAPI backend is running on http://127.0.0.1:8000"
        )


if __name__ == "__main__":
    FlagManager().run()