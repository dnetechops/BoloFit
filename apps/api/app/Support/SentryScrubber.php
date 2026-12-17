<?php

namespace App\Support;

use Sentry\Breadcrumb;
use Sentry\Event;
use Sentry\EventHint;
use Throwable;

/**
 * Last line before anything leaves for Sentry (M36). Keeps: exception types, stack frames (file,
 * line, function), the route PATTERN (/api/v1/vitals/{kind}), release, environment, PHP/OS info.
 * Drops: exception messages, frame arguments, request (URL, headers, body), user, extras, message,
 * breadcrumbs. A health app's errors can echo what a user logged; the stack is enough to fix them.
 */
class SentryScrubber
{
    public const REDACTED = '[redacted]';

    public static function beforeSend(Event $event, ?EventHint $hint = null): ?Event
    {
        try {
            foreach ($event->getExceptions() as $exception) {
                $exception->setValue(self::REDACTED);
                foreach ($exception->getStacktrace()?->getFrames() ?? [] as $frame) {
                    $frame->setVars([]);
                }
            }
            foreach ($event->getStacktrace()?->getFrames() ?? [] as $frame) {
                $frame->setVars([]);
            }
            if ($event->getMessage() !== null) {
                $event->setMessage(self::REDACTED);
            }
            $event->setRequest([]);
            $event->setUser(null);
            $event->setExtra([]);
            $event->setBreadcrumb([]);
            $event->setTransaction(self::routePattern());
        } catch (Throwable) {
            return null; // if it can't be scrubbed, it isn't sent
        }

        return $event;
    }

    public static function dropBreadcrumb(Breadcrumb $breadcrumb): ?Breadcrumb
    {
        return null;
    }

    /** "/api/v1/vitals/{kind}", never the real URL (which can name a lab marker or vital). */
    private static function routePattern(): ?string
    {
        $uri = app()->bound('request') ? request()->route()?->uri() : null; // none in console commands

        return $uri === null ? null : '/'.ltrim($uri, '/');
    }
}
