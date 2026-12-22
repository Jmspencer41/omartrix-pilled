.pragma library

// The character sets, shared by the wallpaper engine and Omartrix Studio's live
// preview (CMake copies this file into the app) so the two always agree.
var sets = {
    katakana: "ｱｲｳｴｵｶｷｸｹｺｻｼｽｾｿﾀﾁﾂﾃﾄﾅﾆﾇﾈﾉﾊﾋﾌﾍﾎﾏﾐﾑﾒﾓﾔﾕﾖﾗﾘﾙﾚﾛﾜﾝ0123456789",
    binary: "01",
    hex: "0123456789ABCDEF",
    alphabet: "ABCDEFGHIJKLMNOPQRSTUVWXYZ",
    code: "0123456789ABCDEF<>/\\|+=*:;#%&@$?~^",
    braille: "⠁⠂⠃⠄⠅⠆⠇⠈⠉⠊⠋⠌⠍⠎⠏⠐⠑⠒⠓⠔⠕⠖⠗⠘⠙⠚⠛⠜⠝⠞⠟",
    runes: "ᚠᚢᚦᚨᚱᚲᚷᚹᚺᚾᛁᛃᛇᛈᛉᛊᛏᛒᛖᛗᛚᛜᛞᛟ"
}

// The characters for a config. "custom" uses the user's own text (falling
// back to katakana while it is empty); anything else is a named set.
function charsFor(cfg) {
    var preset = cfg.preset !== undefined ? cfg.preset : "katakana"
    if (preset === "custom")
        return (cfg.chars !== undefined && cfg.chars !== "") ? cfg.chars : sets.katakana
    return sets[preset] || sets.katakana
}
