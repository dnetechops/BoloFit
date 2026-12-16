<?php

namespace App\Services\VoiceLog;

use App\Models\Food;
use Illuminate\Support\Collection;

/**
 * Finds a food when the exact name or alias is not in the foods table (FoodMatcher's fallback).
 *
 * - SURE: the name is a spelling of a known one: same "key" after lowercasing, dropping a plural
 *   and folding the usual Hindi/English transliteration variants (daal = dal, paneer = panir,
 *   sabji = sabzi, idly = idli, chapatis = chapati). FoodMatcher matches it like an exact name.
 *   A key that two different foods share is never used.
 * - SUGGESTION: only close (a typo or two). Never saved by itself: the app asks "Did you mean ...?".
 * - Otherwise nothing: unknown foods stay unknown.
 */
class FoodSearch
{
    /** @var Collection<string, Food>|null key => food, keys shared by two foods removed */
    private ?Collection $byKey = null;

    /** @return array{food: Food|null, suggestion: Food|null} */
    public function resolve(string $name): array
    {
        $key = self::key($name);
        if ($key === '' || mb_strlen(trim($name)) < 3) {
            return ['food' => null, 'suggestion' => null];
        }

        $index = $this->index();
        if ($index->has($key)) {
            return ['food' => $index->get($key), 'suggestion' => null];
        }

        return ['food' => null, 'suggestion' => $this->closest($key, $index)];
    }

    /** "Daal Makhni!" -> "dal makni"; "Chapatis" -> "capati". */
    public static function key(string $name): string
    {
        $s = mb_strtolower($name);
        $s = preg_replace('/[^\p{L}\p{N}]+/u', ' ', $s);
        $words = array_filter(explode(' ', $s), fn (string $w) => $w !== '');

        return implode(' ', array_map(fn (string $w) => self::foldWord($w), $words));
    }

    private static function foldWord(string $w): string
    {
        // Plurals: "idlis", "parathas", "mangoes" (not "chaas" or "chips" of two letters).
        if (mb_strlen($w) > 4 && str_ends_with($w, 'oes')) {
            $w = mb_substr($w, 0, -2);
        } elseif (mb_strlen($w) > 3 && str_ends_with($w, 's') && ! str_ends_with($w, 'ss') && ! str_ends_with($w, 'aas')) {
            $w = mb_substr($w, 0, -1);
        }

        $w = strtr($w, [
            'ee' => 'i', 'oo' => 'u', 'aa' => 'a', 'ou' => 'u',
            'chh' => 'c', 'ch' => 'c', 'sh' => 's', 'ph' => 'f',
            'kh' => 'k', 'gh' => 'g', 'bh' => 'b', 'dh' => 'd', 'th' => 't', 'jh' => 'j',
            'w' => 'v', 'z' => 'j', 'q' => 'k',
        ]);
        $w = preg_replace('/(.)\1+/u', '$1', $w); // "sabbzi", "pappad"
        if (mb_strlen($w) > 3 && str_ends_with($w, 'y')) {
            $w = mb_substr($w, 0, -1).'i'; // "idly"
        }

        return $w;
    }

    /** A known food within a typo or two of the key, when exactly one food is closest. */
    private function closest(string $key, Collection $index): ?Food
    {
        $len = mb_strlen($key);
        if ($len < 4) {
            return null;
        }
        $max = $len < 8 ? 1 : 2;

        $best = null;
        $bestDistance = PHP_INT_MAX;
        $tied = false;
        foreach ($index as $k => $food) {
            if (abs(mb_strlen($k) - $len) > $max) {
                continue;
            }
            $d = levenshtein($key, $k);
            if ($d < $bestDistance) {
                [$best, $bestDistance, $tied] = [$food, $d, false];
            } elseif ($d === $bestDistance && $best?->id !== $food->id) {
                $tied = true;
            }
        }

        return $bestDistance <= $max && ! $tied ? $best : null;
    }

    /** @return Collection<string, Food> */
    private function index(): Collection
    {
        if ($this->byKey !== null) {
            return $this->byKey;
        }

        $foods = [];
        $shared = [];
        foreach (Food::query()->get() as $food) {
            foreach ([$food->name, ...($food->aliases ?? [])] as $term) {
                $k = self::key($term);
                if ($k === '') {
                    continue;
                }
                if (isset($foods[$k]) && $foods[$k]->id !== $food->id) {
                    $shared[$k] = true;
                }
                $foods[$k] ??= $food;
            }
        }

        return $this->byKey = collect(array_diff_key($foods, $shared));
    }
}
