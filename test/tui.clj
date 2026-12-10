;; Runs the Pi TUI (the command line given) on a 100x32 pseudo-terminal,
;; types Ctrl+D once it shows "fixture complete", and prints everything it
;; drew. Fails when it does not finish within 25 s or never completes.
(require '[clojure.string :as str]
         '[snabb.pty :as pty])

(defn- now [] (/ (System/nanoTime) 1e9))

(let [p (pty/spawn (vec *command-line-args*) {:rows 32 :cols 100 :extra-env {"TERM" "xterm-256color"}})
      out (java.io.ByteArrayOutputStream.)
      deadline (+ (now) 25)
      finished (volatile! false)
      status (volatile! nil)]
  (try
    (loop []
      (when (>= (now) deadline) (throw (RuntimeException. "Pi TUI did not finish before the deadline")))
      (let [data (pty/read p {:timeout-ms 100})]
        (when data
          (when (pos? (alength ^bytes data))
            (.write out ^bytes data)
            (when (> (.size out) (* 2 1024 1024)) (throw (RuntimeException. "TUI output exceeded the test limit")))
            (when (and (not @finished) (str/includes? (.toString out "ISO-8859-1") "fixture complete"))
              (vreset! finished true)
              (pty/write p "\u0004")))
          (if-let [code (pty/wait p {:timeout-ms 0})]
            (vreset! status code)
            (recur)))))
    (finally
      (when (nil? @status)
        (pty/kill p :term)
        (vreset! status (pty/wait p)))
      (pty/hangup p)))
  (.write System/out (.toByteArray out))
  (.flush System/out)
  (when-not @finished (throw (RuntimeException. "Pi TUI did not render the completed fixture"))))
